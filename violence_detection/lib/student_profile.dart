import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ViewProfilePage extends StatefulWidget {
  const ViewProfilePage({super.key, required this.title});

  final String title;

  @override
  State<ViewProfilePage> createState() => _ViewProfilePageState();
}

class _ViewProfilePageState extends State<ViewProfilePage> {
  String name = '';
  String email = '';
  String phone = '';
  String photo = '';
  String dob = '';
  String gender = '';
  String course = '';
  String sem = '';
  String place = '';
  String city = '';
  String district = '';
  String state = '';
  String pin = '';
  String parentname = '';
  String parentemail = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url') ?? '';
      String lid = sh.getString('lid') ?? '';
      String imgUrl = sh.getString('img_url') ?? '';

      if (url.isEmpty || lid.isEmpty) {
        Fluttertoast.showToast(msg: 'Configuration error');
        setState(() => isLoading = false);
        return;
      }

      final apiUrl = Uri.parse('$url/myapp/student_profile/');
      final response = await http.post(apiUrl, body: {'lid': lid});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'ok') {
          setState(() {
            name = data['name'] ?? '';
            email = data['email'] ?? '';
            phone = data['phone'] ?? '';
            photo = imgUrl + (data['img'] ?? '');
            dob = data['dob'] ?? '';
            gender = data['gender'] ?? '';
            course = data['course'] ?? '';
            sem = data['sem'] ?? '';
            place = data['place'] ?? '';
            city = data['city'] ?? '';
            district = data['district'] ?? '';
            state = data['state'] ?? '';
            pin = data['pin'] ?? '';
            parentname = data['parentname'] ?? '';
            parentemail = data['parentemail'] ?? '';
            isLoading = false;
          });
        } else {
          Fluttertoast.showToast(msg: data['message'] ?? 'Profile not found');
          setState(() => isLoading = false);
        }
      } else {
        Fluttertoast.showToast(msg: 'Network Error: ${response.statusCode}');
        setState(() => isLoading = false);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: 'Error: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        title: Text(widget.title),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 20),

            _buildInfoCard('Email', email, Icons.email),
            _buildInfoCard('Phone', phone, Icons.phone),
            _buildInfoCard('Date of Birth', dob, Icons.cake),
            _buildInfoCard('Gender', gender, Icons.person_outline),
            _buildInfoCard('Course', course, Icons.school),
            _buildInfoCard('Semester', sem, Icons.book),
            _buildAddressCard(),
            _buildInfoCard('Parent Name', parentname, Icons.person),
            _buildInfoCard('Parent Email', parentemail, Icons.email),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 60,
            backgroundColor: Colors.white,
            child: CircleAvatar(
              radius: 55,
              backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
              child: photo.isEmpty ? const Icon(Icons.person, size: 50) : null,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(value.isNotEmpty ? value : 'Not provided',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressCard() {
    String fullAddress = '';
    if (place.isNotEmpty) fullAddress += place;
    if (city.isNotEmpty) fullAddress += (fullAddress.isNotEmpty ? ', ' : '') + city;
    if (district.isNotEmpty) fullAddress += (fullAddress.isNotEmpty ? ', ' : '') + district;
    if (state.isNotEmpty) fullAddress += (fullAddress.isNotEmpty ? ', ' : '') + state;
    if (pin.isNotEmpty) fullAddress += (fullAddress.isNotEmpty ? ' - ' : '') + pin;

    return _buildInfoCard('Address', fullAddress, Icons.location_on);
  }
}
