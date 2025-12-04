import 'package:flutter/material.dart';

class StudentProvider extends ChangeNotifier {
  String _name = "";
  String _rollNo = "";
  String _email = "";
  String _faceBase64 = ""; // ⭐ stored face embedding/picture

  // GETTERS
  String get name => _name;
  String get rollNo => _rollNo;
  String get email => _email;
  String get faceBase64 => _faceBase64;

  // SET STUDENT DATA
  void setStudentData({
    required String rollNo,
    required String name,
    required String email,
    required String faceBase64,
  }) {
    _rollNo = rollNo;
    _name = name;
    _email = email;
    _faceBase64 = faceBase64;
    notifyListeners();
  }

  // CLEAR DATA ON LOGOUT
  void clear() {
    _name = "";
    _rollNo = "";
    _email = "";
    _faceBase64 = "";
    notifyListeners();
  }
}
