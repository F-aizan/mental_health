import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:fproject/Bookings.dart';
import 'package:fproject/first_screen.dart';
import 'package:fproject/json_parser/firebase_parse.dart';
import 'package:fproject/login.dart';
import 'background/images.dart';
import 'problems.dart';
import 'appointments.dart';
import 'json_parser/get_user.dart';

class Home extends StatelessWidget{
   Home({super.key});

  final bool theme = false;
  final String v = "Light";
  
  
  @override
  Widget build(BuildContext context) {

//Signing out Current User
    Future<void> signOut() async{
      FirebaseAuth.instance.signOut()
      .then((value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Logged out successfully"),elevation: 4)))
      .then((value) => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => First()), (route) => false))
      .catchError((onError){
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Problem logging out"),elevation: 4));
      });
    }

  
    return Scaffold(
          appBar:AppBar(
            title:Text("Mental Health"),
            actions: [
              IconButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const Appointments())), 
                icon: Icon(Icons.calendar_today),
                tooltip: "Appointments",
                )
            ],
          ),
          //bottom
          body: const MyCard(),
          drawer:Drawer(
            width: 210,
              child: ListView(
                padding: const EdgeInsets.only(top: 20),
                children: [
                   StreamBuilder <List<get_name>>(
                    stream: fetch_name(),
                    builder: (context, snapshot) {
                      if(snapshot.connectionState == ConnectionState.waiting){
                        return Center(child: CircularProgressIndicator(),);
                      }
                      else if(snapshot.hasData){
                        final user = snapshot.data!;

                        return SizedBox(
                          height: 76,
                          child:ListView(
                            children: user.map(User_Tile).toList(),
                          )
                        );
                      }
                      else{
                        return Text("${snapshot.error}");
                      }
                    },
                  ),
                  //login or logout button
                      StreamBuilder(
                            stream: FirebaseAuth.instance.authStateChanges(),
                            builder: (context,snapshot){
                              if(snapshot.connectionState == ConnectionState.waiting){
                                return CircularProgressIndicator();
                              }
                              else if(FirebaseAuth.instance.currentUser != null){
                                return 
                                    ListTile(
                                    title: Text("Logout"),
                                    trailing: Icon(Icons.arrow_forward),
                                    leading: Icon(Icons.logout),
                                    minLeadingWidth: 2,
                                    onTap: (){
                                      FutureBuilder(
                                        future: signOut(),
                                        builder: (context,snapshot) {
                                          if(snapshot.connectionState == ConnectionState.waiting){
                                            return CircularProgressIndicator();
                                          }
                                          else if(snapshot.hasData){
                                            return Text("${snapshot.data}"); 
                                          }
                                          else{
                                            return Text("${snapshot.error}");
                                          }
                                      
                                        });
                                      
                                    }
                                  );
                              }
                              else{
                                return ListTile(
                                  title: Text("Login"),
                                  leading: Icon(Icons.login),
                                  minLeadingWidth: 2,
                                  trailing: Icon(Icons.arrow_forward),
                                  onTap:(){
                                    Navigator.of(context).push(MaterialPageRoute(builder: (context) => const Login()));
                                  }
                                );
                              }
                            }
                            ),
                            ListTile(
                              title: Text("Tests"),
                              leading: Icon(Icons.medical_information),
                              trailing: Icon(Icons.arrow_forward),
                              minLeadingWidth: 2,
                              onTap: () {
                                if(FirebaseAuth.instance.currentUser != null){
                                 Navigator.push(context, MaterialPageRoute(builder: (context) => const Tests()));
                                }
                                else{
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("You need to be logged in")));
                                }
                              }
                            ),
                            ListTile(
                              title: Text("Appointments"),
                              leading: Icon(Icons.person),
                              trailing:Icon(Icons.arrow_forward),
                              minLeadingWidth: 2,
                              onTap: (){
                                if(FirebaseAuth.instance.currentUser != null){
                                  Navigator.of(context).push(MaterialPageRoute(builder: (context) => const Bookings()));
                                }
                                else{
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    elevation: 4,
                                    content: Text("You need to be logged in")),
                                    );
                                }
                              },
                          ),
                          ListTile(
                            title: Text("About"),
                            leading: Icon(Icons.info),
                            minLeadingWidth: 2,
                            trailing: Icon(Icons.arrow_forward),
                            onTap: (){},
                            )
                      ],
                ),
              ),
            );
      } 
}

Widget User_Tile(get_name user) => 
  ListTile(
    leading: Icon(Icons.person),
    title: Text("Hi"),
    subtitle: Text("${user.name}"),
  );

