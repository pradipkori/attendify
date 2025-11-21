// ignore_for_file: file_names, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:attendify/utils/routes.dart';



class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  bool changebutton = false;
 Future<void>  moveToHome(BuildContext context) async {
    setState(() {
                        changebutton = true;
                     });
                     await Future.delayed( Duration(seconds: 1));
                     if (!mounted) return;
                        await Navigator.pushNamed(context, MyRoutes.adminRoute);
                        setState(() {
                        changebutton = false;
                     });
                    }
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
       child: SingleChildScrollView(
        child: Form(
          key: _formKey,
      child: Column(
        children: [
                Image.asset(
                  "assets/images/login_image.png", 
                  fit: BoxFit.cover,
                  ),

                  SizedBox(
                    height: 25,
                  ),

                  

                  Text(
                    "Welcome", style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold
                  ),
                  ),

                
                 Padding(
                   padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 30.0 ),
                   child: Column(
                      children: [
                      TextFormField(
                      decoration: InputDecoration(
                        hintText: "Username"
                      ),
                      validator: (value) {
                              if(value!.isEmpty){
                                    return "username cannot be empty";
                              }
                              return null;
                        },
                    ),
                   
                    TextFormField(
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: "Password"
                      ),
                        validator: (value) {
                              if(value!.isEmpty){
                                    return "password cannot be empty";
                              } else if(value.length < 8) {
                                return "password length should be 8";
                              }
                              return null;
                        },
                    ),

                    SizedBox(
                    height: 40,
                  ),

                  InkWell(
                    onTap: () async {if (_formKey.currentState!.validate()) {
                         await moveToHome(context);
                        }
                    },
                     
                    child: AnimatedContainer(
                      duration: Duration(seconds: 1),
                      height: 50,
                      width: changebutton?50: 150,
                      
                      alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 54, 147, 223),
                          borderRadius: BorderRadius.circular( changebutton?50 : 10)),
                      
                      child: changebutton?
                      Icon(
                        Icons.done,
                        color:Colors.white)
                         :Text("Login", style: TextStyle(
                        color: const Color.fromARGB(255, 254, 254, 254),
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        
                        ),
                        ),
                    ),
                    
                  // ElevatedButton(
                  //       style: ElevatedButton.styleFrom(
                  //        minimumSize: Size(200, 60),
                  //       ),
                      
                  //       onPressed: () {
                  //             Navigator.pushNamed(context, MyRoutes.homeRoute);
                  //       },
                  //       child: Text("Login"),
                        
                  //  )
                    ), 
                  ], // ✅ End of inner Column children
                ),
              ), // ✅ End of Padding
            ], // ✅ End of outer Column children
          ),
        ),
      ),
    );
  }
}