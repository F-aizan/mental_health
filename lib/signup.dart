import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import  'package:firebase_auth/firebase_auth.dart';



 final formkey = GlobalKey<FormState>();

//Signup class
class Signup extends StatefulWidget{
  
  @override
  State<Signup> createState() => Signupstate();

}

class Signupstate extends State<Signup>{

  bool isUsersignup = false;
  bool isCounsellorsignup = false;
  bool obscureText = true;
  final myname = TextEditingController();
  final myPassword = TextEditingController();
  final confpass = TextEditingController();
  final myEmail = TextEditingController();

  


  @override
  void toggle(){
    setState(() {
      obscureText = !obscureText;
    });
  }


  @override
  Widget build(BuildContext context){

//Adding  user 
  Future<void> addUser() async{
    if(formkey.currentState!.validate()){
      setState(() {
        isUsersignup = true;
      });
     var ref = FirebaseFirestore.instance.collection('Users');
     FirebaseAuth.instance.createUserWithEmailAndPassword(email: myEmail.text,password: myPassword.text)
       .then((value) => 
       ref.add({
        "Name":myname.text,
        "Email":myEmail.text,
        "Pasword":myPassword.text
        })
      .then((value) => setState(() => isUsersignup = false))
      .then((value) =>{
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Signed up successfully"),elevation: 4))
    })
      .catchError((e) { 
        setState(() => isUsersignup = false);
        final FirebaseAuthException err = e;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${err.message}")));
      }));
    } 
  }

  Future<void> addCounsellor() async{
    if(formkey.currentState!.validate()){
     var cou = FirebaseFirestore.instance.collection('Counsellors');
     setState(() {
       isCounsellorsignup = true;
     });
       FirebaseAuth.instance.createUserWithEmailAndPassword(email: myEmail.text,password: myPassword.text)
       .then((value) => 
       cou.add({
        "Name":myname.text,
        "Email":myEmail.text,
        "Pasword":myPassword.text
        })
      .then((value) => setState(() => isCounsellorsignup = false))
      .then((value) => {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Signed up successfully"),elevation: 4))
    })
      .then((value) => FirebaseAuth.instance.currentUser!.updateDisplayName(myname.text))
      .catchError((e) { 
        setState(() => isCounsellorsignup = false);
        final FirebaseAuthException err = e;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${err.message}")));
      }));
    }
  }

    return Scaffold(
      resizeToAvoidBottomInset: true,
        body:Form(
        key: formkey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisAlignment:MainAxisAlignment.spaceAround,
          children:<Widget> [
          //Top Toxt
            Padding(
              padding: EdgeInsets.only(right: 270),
              child: Text("Signup ",style:TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                ),
                textAlign: TextAlign.end,
                ),
            ),
          //Name field
          Padding(padding: EdgeInsets.only(bottom: 30),
          child:TextFormField(
            controller: myname,
            initialValue: null,
            validator: (value) {
              if(value == null || value.isEmpty){
                return "Name can't be empty";
              }
              return null;
            },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              label: Text("Name"),
              hintText: "Full Name"
            ),
            ),
          ),


          //Email field
          Padding(padding:EdgeInsets.only(),
          child: TextFormField(
            initialValue: null,
            controller: myEmail,
            validator: (value) {
            if(value == null || value.isEmpty){
              return "Email can't be empty";
            }
            else if(!value.startsWith("[0-9][@#%^&*()!~`{}\|/?,;:'-_+=]") && !value.contains("@")){
              if(!value.endsWith(".")){
              return "Email format not valid";
            }
            }
            },
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              label: Text("Email"),
              hintText: "Enter Email"
            ),
            ),
          ),
          
          //Password field
          Padding(padding: EdgeInsets.only(),
            child: TextFormField(
              initialValue: null,
              controller: myPassword,
              validator:(value) {
                if(value == null || value.isEmpty){
                  return "Password can't be empty";
                }
                else if(value.length < 8){
                  return "Password too short";
                }
                return null;
              },
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                label: Text("Password"),
                hintText: "Enter Password",
                suffixIcon: IconButton(onPressed: toggle, icon:Icon(obscureText ? Icons.remove_red_eye: Icons.remove_red_eye_outlined))
              ),
              obscureText: obscureText,
              ),
            ),
            
          //Re-enter password Field
            Padding(
              padding: EdgeInsets.only(),
            child: TextFormField(
              initialValue: null,
              controller: confpass,
              validator:(value) {
                if(value != myPassword.text)
                return "Passwords do not match";
              },
              decoration: InputDecoration(
                border:OutlineInputBorder(),
                label: Text("Re-Enter Password"),
                hintText: "Confirm Password",
              ),
              obscureText: true,
              ),
            ),
            //Signup Counsellor
            Container(
              decoration: BoxDecoration(color: Colors.purple,borderRadius: BorderRadius.circular(10)),
            child:TextButton(
              onPressed: (){
                FutureBuilder(
                  future: addUser(),
                  builder: (context,snapshot) {
                  if(snapshot.connectionState == ConnectionState.waiting){
                    return CircularProgressIndicator();
                    }
                  else if(snapshot.hasError){
                    return Text("${snapshot.error}");
                  }
                  else{
                    return Text("${snapshot.data}");
                  }
                }
                );
              },
                style: TextButton.styleFrom(
                  elevation: 10,
                  shadowColor: Color(0xFF000000),
                  side: BorderSide(width: 5,color: Colors.white),
                  fixedSize: Size(350, 50)),
                child: isUsersignup ? Center(child: CircularProgressIndicator(color: Colors.white)) : Text("Signup as User", style: TextStyle(color: Colors.white)),
              ),
            ),
            Container(//Signup Button
            decoration: BoxDecoration(color: Colors.black,borderRadius: BorderRadius.circular(10)),
            child:TextButton(
              onPressed: (){
                FutureBuilder(
                  future: addCounsellor(),
                  builder: (context,snapshot) {
                  if(snapshot.connectionState == ConnectionState.waiting){
                    return CircularProgressIndicator();
                    }
                  else if(snapshot.hasError){
                    return Text("${snapshot.error}");
                  }
                  else{
                    return Text("${snapshot.data}");
                  }
                }
                );
              },
                style: TextButton.styleFrom(
                  elevation: 10,
                  fixedSize: Size(350, 50),
                  side: BorderSide(width: 5,color: Colors.white)
                  ),
                  
                child: isCounsellorsignup ? Center(child: CircularProgressIndicator(color: Colors.white)) : Text("Signup as Counsellor", style: TextStyle(color: Colors.white),),
            ),
          )
          ])
      )
      );  
  }
}


  



