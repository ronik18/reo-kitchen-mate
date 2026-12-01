import 'package:material_ui/material_ui.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api.dart';

const green=Color(0xff315b2b), cream=Color(0xfffffbf4);
final api=KitchenApi();
Future<void> main() async {WidgetsFlutterBinding.ensureInitialized();await api.restore();runApp(const KitchenMate());}
class KitchenMate extends StatelessWidget {const KitchenMate({super.key});@override Widget build(BuildContext context)=>AnimatedBuilder(animation:api,builder:(context,_)=>MaterialApp(title:'Kitchen Mate',debugShowCheckedModeBanner:false,theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:green),scaffoldBackgroundColor:cream,inputDecorationTheme:InputDecorationTheme(border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)))),home:api.signedIn?const Dashboard():const SignIn()));}
class SignIn extends StatefulWidget {const SignIn({super.key});@override State<SignIn> createState()=>_SignInState();}
class _SignInState extends State<SignIn> {final phone=TextEditingController(),otp=TextEditingController();bool sent=false,busy=false;String? error;
 Future<void> execute(Future<void> Function() work)async{setState((){busy=true;error=null;});try{await work();}catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Icon(Icons.home_outlined,size:68,color:green),const Text('Kitchen Mate',textAlign:TextAlign.center,style:TextStyle(fontSize:34,fontWeight:FontWeight.bold,color:green)),const SizedBox(height:28),TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Mobile number',hintText:'+91...')),if(sent)...[const SizedBox(height:12),TextField(controller:otp,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Six-digit code'))],if(error!=null)Padding(padding:const EdgeInsets.all(8),child:Text(error!,style:const TextStyle(color:Colors.red))),const SizedBox(height:12),FilledButton(onPressed:busy?null:()=>execute(()async{if(!sent){await api.request('POST','/auth/otp/request',{'mobile':phone.text.trim()});setState(()=>sent=true);}else{await api.signIn(await api.request('POST','/auth/otp/verify',{'mobile':phone.text.trim(),'otp':otp.text.trim()}));}}),child:Text(sent?'Verify code':'Send code')),OutlinedButton(onPressed:busy?null:()=>execute(()async{const clientId=String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');final account=await GoogleSignIn(serverClientId:clientId).signIn();if(account==null)return;final token=(await account.authentication).idToken;if(token==null)throw Exception('Google did not return an ID token');await api.signIn(await api.request('POST','/auth/google',{'credential':token}));}),child:const Text('Continue with Google'))]))))));}
class Dashboard extends StatefulWidget {const Dashboard({super.key});@override State<Dashboard> createState()=>_DashboardState();}
class _DashboardState extends State<Dashboard>{Map<String,dynamic>? profile;List<Map<String,dynamic>> members=[],catalogue=[],items=[],recommendations=[];bool busy=true,out=false;String category='Dairy';String? error;
 Future<void> load()async{try{final results=await Future.wait([api.request('GET','/profile'),api.request('GET','/catalogue'),api.request('GET','/inventory'),api.request('GET','/recommendations')]);if(!mounted)return;setState((){profile=results[0]['profile'] as Map<String,dynamic>?;members=(results[0]['members'] as List).cast<Map<String,dynamic>>();catalogue=(results[1]['items'] as List).cast<Map<String,dynamic>>();items=(results[2]['items'] as List).cast<Map<String,dynamic>>();recommendations=(results[3]['items'] as List).cast<Map<String,dynamic>>();error=null;busy=false;});}catch(e){if(mounted)setState((){error='$e';busy=false;});}}
 @override void initState(){super.initState();load();}
 Future<void> act(Future<void> Function() work)async{try{await work();await load();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}}
 Future<void> editProfile()async{final name=TextEditingController(text:profile?['name']?.toString()??''),age=TextEditingController(text:profile?['age']?.toString()??'');await showDialog(context:context,builder:(ctx)=>AlertDialog(title:Text(profile==null?'Step 1 of 2 · Your profile':'Household profile'),content:SizedBox(width:380,child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Name')),const SizedBox(height:12),TextField(controller:age,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Age')),...members.map((m)=>ListTile(title:Text('${m['name']}'),subtitle:Text('Age ${m['age']}'),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{await act(()async{await api.request('DELETE','/members/${m['id']}');});if(ctx.mounted)Navigator.pop(ctx);}))),TextButton.icon(icon:const Icon(Icons.add),label:const Text('Add family member'),onPressed:()async{final n=TextEditingController(),a=TextEditingController();await showDialog(context:ctx,builder:(inner)=>AlertDialog(title:const Text('Family member'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'Name')),TextField(controller:a,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Age'))]),actions:[FilledButton(onPressed:()async{final value=int.tryParse(a.text);if(n.text.trim().isEmpty||value==null)return;await act(()async{await api.request('POST','/members',{'name':n.text.trim(),'age':value});});if(inner.mounted)Navigator.pop(inner);if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Add'))]));})])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{final value=int.tryParse(age.text);if(name.text.trim().isEmpty||value==null)return;await act(()async{await api.request('PUT','/profile',{'name':name.text.trim(),'age':value});});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Finish Setup'))]));}
 Future<void> addItem()async{if(profile==null){await editProfile();if(!mounted||profile==null)return;}Map<String,dynamic>? selected;final search=TextEditingController(),quantity=TextEditingController(text:'1');await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(title:const Text('Add Item'),content:SizedBox(width:400,child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:search,onChanged:(_)=>update((){}),decoration:const InputDecoration(labelText:'Item Name *',prefixIcon:Icon(Icons.search))),SizedBox(height:160,child:ListView(children:catalogue.where((c)=>'${c['name']}'.toLowerCase().contains(search.text.toLowerCase())).take(6).map((c)=>ListTile(title:Text('${c['name']}'),onTap:()=>update((){selected=c;search.text='${c['name']}';}))).toList())),Text('Category: ${selected?['category']??'—'} · Unit: ${selected?['unit']??'—'}'),TextField(controller:quantity,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Quantity *'))])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:selected==null?null:()async{final value=double.tryParse(quantity.text);if(value==null||value<=0)return;await act(()async{await api.request('PUT','/inventory',{'catalogue_id':selected!['id'],'quantity':value,'action':'add'});});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Add Item'))])));}
 Future<void> change(Map<String,dynamic> item,String action)async{final qty=TextEditingController(text:'${item['quantity']}');if(action=='restock'||action=='adjust'){final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(action=='restock'?'Restock':'Update quantity'),content:TextField(controller:qty,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(suffixText:'${item['catalogue']['unit']}')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))]));if(ok!=true)return;}final value=double.tryParse(qty.text);if(value==null)return;await act(()async{await api.request('PUT','/inventory',{'catalogue_id':item['catalogue_id'],'quantity':value,'action':action});});}
 Future<void> review()async{if(recommendations.isEmpty)return;final r=recommendations.first;final item=items.where((i)=>i['catalogue_id']==r['catalogue_id']).firstOrNull;await showDialog(context:context,builder:(ctx)=>AlertDialog(title:Text('${item?['catalogue']?['name']??'Item'} might be out of stock'),content:Text('${r['reason']}\n\nAccept records a replenishment intention. Postpone for three days.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close')),...['reject','postpone','accept'].map((decision)=>TextButton(onPressed:()async{await act(()async{await api.request('POST','/recommendations/${r['id']}/respond',{'action':decision});});if(ctx.mounted)Navigator.pop(ctx);},child:Text(decision))) ]));}
 @override
 Widget build(BuildContext context) {
   final visible = items.where((i) =>
     (out ? i['status'] != 'active' : i['status'] == 'active') &&
     i['catalogue']['category'] == category).toList();
   return Scaffold(
     body: SafeArea(
       child: busy
         ? const Center(child: CircularProgressIndicator())
         : Column(children: [
             Expanded(
               child: RefreshIndicator(
                 onRefresh: load,
                 child: ListView(
                   padding: const EdgeInsets.all(18),
                   children: [
                     Row(children: [
                       const Icon(Icons.home_outlined, color: green, size: 38),
                       const Text('Kitchen\nMate', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: green)),
                       const Spacer(),
                       IconButton(onPressed: review, icon: const Icon(Icons.notifications_none)),
                       IconButton(onPressed: editProfile, icon: const Icon(Icons.account_circle_outlined)),
                       IconButton(onPressed: () => api.signOut(), icon: const Icon(Icons.logout)),
                     ]),
                     const SizedBox(height: 24),
                     Text('Good morning, ${profile?['name'] ?? 'there'}!', style: const TextStyle(fontSize: 29, fontWeight: FontWeight.bold, color: green)),
                     if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
                     const SizedBox(height: 18),
                     Card(color: const Color(0xffffdfac), child: ListTile(
                       leading: const Icon(Icons.warning_amber, color: Colors.deepOrange),
                       title: Text('${recommendations.length} items might be out of stock'),
                       trailing: TextButton(onPressed: review, child: const Text('Review ›')),
                     )),
                     const SizedBox(height: 16),
                     Row(children: [
                       Expanded(child: FilledButton(onPressed: () => setState(() => out = false), child: const Text('Your Kitchen'))),
                       Expanded(child: OutlinedButton(onPressed: () => setState(() => out = true), child: Text('Out of Stock (${items.where((i) => i['status'] != 'active').length})'))),
                     ]),
                     SizedBox(height: 60, child: ListView(
                       scrollDirection: Axis.horizontal,
                       children: ['Dairy','Snacks','Grains','Vegetables','Fruits','Other'].map((c) =>
                         Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(
                           label: Text(c), selected: category == c,
                           onSelected: (_) => setState(() => category = c),
                         ))).toList(),
                     )),
                     if (visible.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Text('No items here yet.')),
                     ...visible.map((i) => Card(child: ListTile(
                       leading: const Icon(Icons.kitchen_outlined, color: green),
                       title: Text('${i['catalogue']['name']}', style: TextStyle(color: i['status'] == 'dismissed' ? Colors.grey : Colors.black)),
                       subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                         Text('${i['quantity']} ${i['catalogue']['unit']}'),
                         if (out) Wrap(children: [
                           if (i['status'] == 'out') TextButton(onPressed: () => change(i, 'restock'), child: const Text('Restock')),
                           TextButton(onPressed: () => change(i, 'queue_back'), child: const Text('Queue Back')),
                         ]),
                       ]),
                       trailing: out ? null : PopupMenuButton<String>(
                         onSelected: (v) => change(i, v),
                         itemBuilder: (_) => [
                           const PopupMenuItem(value: 'adjust', child: Text('Update quantity')),
                           const PopupMenuItem(value: 'mark_out', child: Text('Mark out of stock')),
                         ],
                       ),
                     ))),
                   ],
                 ),
               ),
             ),
             Padding(padding: const EdgeInsets.all(16), child: SizedBox(
               width: double.infinity,
               child: FilledButton.icon(
                 style: FilledButton.styleFrom(backgroundColor: green, padding: const EdgeInsets.all(16)),
                 onPressed: addItem,
                 icon: const Icon(Icons.add),
                 label: const Text('Add Items'),
               ),
             )),
           ]),
     ),
   );
 }
}
