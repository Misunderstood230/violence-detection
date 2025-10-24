import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fluttertoast/fluttertoast.dart';

class SecurityOutpassPage extends StatefulWidget {
  const SecurityOutpassPage({super.key, required String title});

  @override
  State<SecurityOutpassPage> createState() => _SecurityOutpassPageState();
}

class _SecurityOutpassPageState extends State<SecurityOutpassPage> {
  List<Map<String, dynamic>> outpasses = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOutpasses();
  }

  Future<void> _loadOutpasses() async {
    setState(() => isLoading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url") ?? "";

      final response = await http.get(Uri.parse("$url/myapp/security_allow_outpasses/"));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == "ok") {
          setState(() {
            outpasses = List<Map<String, dynamic>>.from(data['data']);
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _handleStatusAction(String sid, String currentStatus) async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url") ?? "";

      String endpoint;
      String successMessage;

      // Check the ch_status field
      if (currentStatus == 'OUT') {
        // Student is OUT, so allow Check In
        endpoint = 'markin_gatepass';
        successMessage = "Student Checked In ✅";
      } else {
        // Student is not OUT yet, so allow Check Out
        endpoint = 'markout_gatepass';
        successMessage = "Student Checked Out ✅";
      }

      final apiUrl = Uri.parse("$url/myapp/$endpoint/");
      final response = await http.post(apiUrl, body: {'sid': sid});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == "ok") {
          Fluttertoast.showToast(msg: successMessage);
          _loadOutpasses(); // Reload to update the list
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.deepPurple.shade400,
              Colors.deepPurple.shade800,
              Colors.indigo.shade900,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header Section
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      'Approved Outpasses',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // Main Content Area
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFF5F6FA),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  child: isLoading
                      ? Center(
                    child: CircularProgressIndicator(
                      color: Colors.deepPurple.shade600,
                    ),
                  )
                      : outpasses.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 80,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No approved outpasses",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: outpasses.length,
                    itemBuilder: (context, index) {
                      final outpass = outpasses[index];
                      final chStatus = outpass['ch_status'] ?? '';
                      final isCheckedOut = chStatus == 'OUT';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Student Info
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundImage: NetworkImage(outpass['img']),
                                    radius: 30,
                                    backgroundColor: Colors.deepPurple.shade100,
                                    onBackgroundImageError: (_, __) {},
                                    child: outpass['img'] == null || outpass['img'].isEmpty
                                        ? Icon(Icons.person, size: 30, color: Colors.deepPurple.shade600)
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          outpass['name'],
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          outpass['dept'],
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Date and Time Info
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.calendar_today,
                                          size: 18,
                                          color: Colors.deepPurple.shade600,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          "Date: ${outpass['date']}",
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.access_time,
                                          size: 18,
                                          color: Colors.deepPurple.shade600,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          "From: ${outpass['fromtime']}  To: ${outpass['totime']}",
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Single Status Button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => _handleStatusAction(
                                      outpass['id'].toString(), chStatus),
                                  icon: Icon(
                                    isCheckedOut ? Icons.login : Icons.logout,
                                    size: 20,
                                  ),
                                  label: Text(
                                    isCheckedOut ? "Check In" : "Check Out",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isCheckedOut
                                        ? Colors.green.shade600
                                        : Colors.red.shade600,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}