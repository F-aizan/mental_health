import 'package:flutter/material.dart';
import 'package:fproject/home.dart';
import 'package:fproject/signup.dart';
import 'login.dart';
import 'home.dart';

class First extends StatelessWidget{
  const First({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      body:Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Container(
            height: 500,
            decoration: BoxDecoration(image: DecorationImage(
              image: AssetImage("assets/images/welcome_screen.jpg"),
              fit: BoxFit.fitWidth
              )),
          ),
            Container(
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(10)
                ),
              child: TextButton(
                style: TextButton.styleFrom(
                  fixedSize: Size(350,50),
                  shadowColor: Colors.black,
                  side: BorderSide(width: 5,color: Colors.white)
                  ),
                onPressed: (){
                  Navigator.of(context).push(MaterialPageRoute(builder: (context) => const Login()));
                }, 
                child: Text("Login")
                ),
            ),
            Container(
              decoration: BoxDecoration(color: Colors.purple,borderRadius: BorderRadius.circular(10)),
              child: TextButton(
              style: TextButton.styleFrom(
                fixedSize: Size(350,50),
                shadowColor: Colors.black,
                side: BorderSide(width: 5,color: Colors.white)
                ),
              onPressed: (){
                Navigator.of(context).push(MaterialPageRoute(builder: (context) =>  Signup()));
              }, 
              child: Text("Create Account")
              ),
            )
        ],
      )

    );
  }
  
}