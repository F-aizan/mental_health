import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fproject/Bookings.dart';
import 'package:fproject/bipolar.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';




//Booking Appointments  
class Bookings extends StatefulWidget {
  const Bookings({super.key});


@override
State<Bookings> createState() => BookingState();
}



class BookingState extends State<Bookings>{

  bool isloading = false;
  final form_key = GlobalKey<FormState>();
  DateTime in_date = DateTime.now();
  final d_controller = TextEditingController();
  String? _coun_value;
  String? _time_value;
   

  Future<DateTime?> getdate() =>
  showDatePicker(
    context: context,
    initialDate: in_date, 
    firstDate: DateTime(2023,1,2), 
    lastDate: DateTime(2024,12,31),
    );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text("Book Your Appointments Here",style: TextStyle(fontWeight: FontWeight.bold)),

            DropdownButtonFormField(
              value: _coun_value,
              hint: Text("Choose Counsellor"),
              items: [
                DropdownMenuItem(child: Text("Counsellor1"),value: "Counsellor1",),
                DropdownMenuItem(child: Text("Counsellor2"),value: "Counsellor2",),
                DropdownMenuItem(child: Text("Counsellor3"),value: "Counsellor3",),
                DropdownMenuItem(child: Text("Counsellor4"),value: "Counsellor4",),
                DropdownMenuItem(child: Text("Counsellor5"),value: "Counsellor5",),
              ], 
              onChanged: (dynamic value){
                setState(() {
                  _coun_value = value.toString();
                });
              }  
              ),
            TextFormField(
              controller:d_controller,
              decoration:InputDecoration(
                hintText:"Pick Date",
                labelText: "Pick Date",
                suffixIcon: IconButton(
                  onPressed: ()async{
                    final date = await getdate();
                    if(date == null) return;
                    else{
                      setState(() {
                        d_controller.text = date.toString().replaceFirst("00:00:00.000", "");
                      });
                    }
                  },
                  icon:Icon(Icons.calendar_today)
                  ),
              )
            ),
            DropdownButtonFormField(
              value: _time_value,
              hint: Text("Pick Time"),
              decoration: InputDecoration(
                hintText: "Pick Time",
                label: Text("Pick Time")
              ),
              items: [
                DropdownMenuItem(child: Text("10am - 11am"),value: "10am - 11am",),
                DropdownMenuItem(child: Text("11am - 12pm"),value: "11am - 12pm",),
                DropdownMenuItem(child: Text("2pm - 3pm"),value: "2pm - 3pm",),
                DropdownMenuItem(child: Text("3pm - 4pm"),value: "3pm - 4pm",),
              ], 
              onChanged: (dynamic value){
                setState(() {
                  _time_value = value.toString();
                });
              }  
              ),
            Container(
              decoration: BoxDecoration(color: Colors.black,borderRadius: BorderRadius.circular(10)),
            child:TextButton(
              style: TextButton.styleFrom(
                fixedSize: Size(350,50),
                shadowColor: Colors.black,
                side: BorderSide(width: 5,color: Colors.white),
                primary: Theme.of(context).primaryColorLight,
                elevation: 10,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                ),
              onPressed: ()async{
                await dotenv.load(fileName: "mail.env",isOptional: true);
                if(d_controller.text != "" && _coun_value != "" && _time_value != null){
                  
                  final message = Message()
                  ..from = Address("faizanlatief09@gmail.com", 'Sender')
                  ..recipients.add("anonymousdummy238@gmail.com")
                  ..subject = 'New appointment😀'
                  ..html = "</p> \n <p>Counsellor: ${_coun_value}</p> \n <p>Date: ${d_controller.text}  </p> \n <p>Time: ${_time_value} </p>";
                  try {
                    var smtp_server = gmail("faizanlatief09@gmail.com", "npoxjziqmwotkgls");
                    setState(() {
                      isloading = true;
                    });
                    await send(message, smtp_server)
                    .then((value) => setState(() => isloading = false));
                    } on MailerException catch (e) {
                      print('Message not sent.'+ e.toString());
                      for (var p in e.problems) {
                        print('Problem: ${p.code}: ${p.msg}');
                        }
                    }
                FirebaseFirestore.instance.collection("Appointments")
                .add({
                  "Counsellor Name":_coun_value,
                  "Date": d_controller.text,
                  "Time": _time_value,
                  "uid":FirebaseAuth.instance.currentUser!.email
                })
                .then((value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Appointment set successfully"),
                  action: SnackBarAction(
                    label: "View List", 
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const Appointments()))
                    ))))
                .catchError((e){
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$e")));
                });
                }
                else{
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please fill the details correctly")));
                }
              }, 
              child: isloading ? Center(child: CircularProgressIndicator()) : Text("Submit", style: TextStyle(color: Colors.white))
              )
            )
            ])
        );
  }
}
