import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'json_parser/firebase_parse.dart';


//Appointments Class
class Appointments extends StatelessWidget{
  const Appointments({Key?key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    return Scaffold(
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          Text("My Appointments",style: TextStyle(fontWeight: FontWeight.bold,fontSize: 22)),
          Divider(),
          StreamBuilder<List<parse_json>>(
            stream: get_data(),
            builder: (context, snapshot) {
              if(snapshot.connectionState == ConnectionState.waiting){
                return Center(child:CircularProgressIndicator());
              }
              else if(snapshot.hasData){
                final users = snapshot.data!;
                return ListView(
                    children: users.map(builddata).toList()
              );
            }
            else{
              return Text("${snapshot.error}");
            }
          }
        )
        ],
      )
    );
  }
}

Widget builddata(parse_json user) =>
    Material(
      shadowColor: Colors.black, 
      elevation: 10,
      borderRadius: BorderRadius.circular(10),
      child:ListTile(
        leading: CircleAvatar(),
        title: Text("Counsellor Name: ${user.name}"),
        subtitle: Text("Date: ${user.date}" +"\n"+ "Time: ${user.time}"),
        isThreeLine: true,
      )
    );
