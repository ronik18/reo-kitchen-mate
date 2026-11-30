-- Apply in a dedicated Supabase project. Auth providers: phone OTP and Google.
create extension if not exists pgcrypto;
create table households (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references auth.users(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 100),
  age integer not null check (age between 1 and 120),
  created_at timestamptz not null default now()
);
create table family_members (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 100),
  age integer not null check (age between 0 and 120)
);
create table catalogue (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  category text not null check (category in ('Dairy','Snacks','Grains','Vegetables','Fruits','Other')),
  unit text not null check (unit in ('kg','g','L','ml','pieces','pack','other'))
);
create table inventory (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households(id) on delete cascade,
  catalogue_id uuid not null references catalogue(id),
  quantity numeric(12,3) not null check (quantity >= 0),
  status text not null default 'active' check (status in ('active','out','dismissed')),
  updated_at timestamptz not null default now(),
  unique (household_id, catalogue_id)
);
create table inventory_events (
  id bigint generated always as identity primary key,
  household_id uuid not null references households(id) on delete cascade,
  inventory_id uuid not null references inventory(id) on delete cascade,
  old_quantity numeric(12,3),
  new_quantity numeric(12,3) not null,
  action text not null check (action in ('add','adjust','restock','queue_back','reject')),
  created_at timestamptz not null default now()
);
create table recommendations (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households(id) on delete cascade,
  inventory_id uuid not null references inventory(id) on delete cascade,
  reason text not null,
  status text not null default 'pending' check (status in ('pending','accepted','postponed','rejected')),
  remind_at timestamptz,
  created_at timestamptz not null default now(),
  unique (inventory_id, status)
);
create index inventory_household_status on inventory(household_id,status);
create index events_item_date on inventory_events(inventory_id,created_at desc);
create index recommendations_due on recommendations(household_id,status,remind_at);
create function owns_household(h uuid) returns boolean language sql stable security definer set search_path=public as $$
 select exists (select 1 from households where id=h and owner_id=auth.uid());
$$;
alter table households enable row level security;
alter table family_members enable row level security;
alter table catalogue enable row level security;
alter table inventory enable row level security;
alter table inventory_events enable row level security;
alter table recommendations enable row level security;
create policy households_own on households for all to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
create policy family_own on family_members for all to authenticated using (owns_household(household_id)) with check (owns_household(household_id));
create policy catalogue_read on catalogue for select to authenticated using (true);
create policy inventory_read on inventory for select to authenticated using (owns_household(household_id));
create policy events_own on inventory_events for select to authenticated using (owns_household(household_id));
create policy recommendations_read on recommendations for select to authenticated using (owns_household(household_id));
-- Atomic inventory mutation and audit trail. Client cannot forge event rows.
create function set_inventory(p_household uuid,p_catalogue uuid,p_quantity numeric,p_status text,p_action text)
returns inventory language plpgsql security definer set search_path=public as $$
declare old_row inventory; new_row inventory;
begin
 if not owns_household(p_household) then raise exception 'Forbidden'; end if;
 if p_quantity < 0 or p_status not in ('active','out','dismissed') or p_action not in ('add','adjust','restock','queue_back','reject') then raise exception 'Invalid inventory update'; end if;
 select * into old_row from inventory where household_id=p_household and catalogue_id=p_catalogue for update;
 insert into inventory(household_id,catalogue_id,quantity,status) values(p_household,p_catalogue,p_quantity,p_status)
 on conflict(household_id,catalogue_id) do update set quantity=excluded.quantity,status=excluded.status,updated_at=now()
 returning * into new_row;
 insert into inventory_events(household_id,inventory_id,old_quantity,new_quantity,action)
 values(p_household,new_row.id,old_row.quantity,new_row.quantity,p_action);
 return new_row;
end $$;
revoke all on function set_inventory(uuid,uuid,numeric,text,text) from public;
grant execute on function set_inventory(uuid,uuid,numeric,text,text) to authenticated;
insert into catalogue(name,category,unit) values
 ('Milk','Dairy','L'),('Curd','Dairy','g'),('Paneer','Dairy','g'),
 ('Rice','Grains','kg'),('Wheat Flour','Grains','kg'),('Sugar','Grains','kg'),
 ('Tomato','Vegetables','kg'),('Cherry Tomato','Vegetables','g'),('Tomato Sauce','Other','pack'),
 ('Apple','Fruits','pieces'),('Banana','Fruits','pieces'),('Biscuits','Snacks','pack')
on conflict(name) do nothing;

-- Only actual zero quantity creates an initial recommendation; no inferred claims.
create function recommend_zero_stock() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if new.quantity = 0 and new.status = 'active' then
   insert into recommendations(household_id,inventory_id,reason) values(new.household_id,new.id,'Recorded quantity is zero')
   on conflict(inventory_id,status) do nothing;
 end if;
 return new;
end $$;
create trigger inventory_zero after insert or update of quantity on inventory for each row execute function recommend_zero_stock();
create function respond_recommendation(p_id uuid,p_response text) returns void language plpgsql security definer set search_path=public as $$
declare r recommendations;
begin
 select * into r from recommendations where id=p_id for update;
 if not found or not owns_household(r.household_id) then raise exception 'Forbidden'; end if;
 if r.status <> 'pending' or p_response not in ('accepted','postponed','rejected') then raise exception 'Invalid response'; end if;
 update recommendations set status=p_response,remind_at=case when p_response='postponed' then now()+interval '3 days' else null end where id=p_id;
 if p_response='rejected' then update inventory set status='dismissed',updated_at=now() where id=r.inventory_id; end if;
end $$;
revoke all on function respond_recommendation(uuid,text) from public;
grant execute on function respond_recommendation(uuid,text) to authenticated;
