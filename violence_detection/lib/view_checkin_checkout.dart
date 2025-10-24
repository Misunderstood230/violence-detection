import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fluttertoast/fluttertoast.dart';

class CheckInCheckOutPage extends StatefulWidget {
  const CheckInCheckOutPage({Key? key}) : super(key: key);

  @override
  State<CheckInCheckOutPage> createState() => _CheckInCheckOutPageState();
}

class _CheckInCheckOutPageState extends State<CheckInCheckOutPage> {
  List<CheckInOutRecord> records = [];
  List<CheckInOutRecord> filteredRecords = [];
  bool isLoading = true;
  String searchQuery = '';
  DateTime? fromDate;
  DateTime? toDate;

  @override
  void initState() {
    super.initState();
    fetchCheckInOutRecords();
  }

  Future<void> fetchCheckInOutRecords() async {
    setState(() {
      isLoading = true;
    });

    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url") ?? '';
      String lid = sh.getString("lid") ?? '';

      if (url.isEmpty || lid.isEmpty) {
        Fluttertoast.showToast(
          msg: "Session expired. Please login again.",
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
        setState(() => isLoading = false);
        return;
      }

      final urls = Uri.parse("$url/myapp/parent_view_checkincheckout/");
      final response = await http.post(
        urls,
        body: {'lid': lid},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'ok') {
          setState(() {
            records = (data['data'] as List)
                .map((json) => CheckInOutRecord.fromJson(json))
                .toList();
            filteredRecords = records;
            isLoading = false;
          });
        } else {
          Fluttertoast.showToast(
            msg: data["message"] ?? "Failed to load records",
            backgroundColor: Colors.red,
            textColor: Colors.white,
          );
          setState(() => isLoading = false);
        }
      } else {
        Fluttertoast.showToast(
          msg: "Network error: ${response.statusCode}",
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
        setState(() => isLoading = false);
      }
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Error: $e",
        backgroundColor: Colors.red,
        textColor: Colors.white,
      );
      setState(() => isLoading = false);
    }
  }

  void filterRecords() {
    setState(() {
      filteredRecords = records.where((record) {
        bool matchesSearch = true;
        bool matchesDateRange = true;

        if (searchQuery.isNotEmpty) {
          matchesSearch = record.type.toLowerCase().contains(searchQuery.toLowerCase()) ||
              record.date.toLowerCase().contains(searchQuery.toLowerCase()) ||
              record.time.toLowerCase().contains(searchQuery.toLowerCase());
        }

        if (fromDate != null || toDate != null) {
          try {
            DateTime recordDate = DateFormat('yyyy-MM-dd').parse(record.date);
            if (fromDate != null && recordDate.isBefore(fromDate!)) {
              matchesDateRange = false;
            }
            if (toDate != null && recordDate.isAfter(toDate!)) {
              matchesDateRange = false;
            }
          } catch (e) {
            matchesDateRange = true;
          }
        }

        return matchesSearch && matchesDateRange;
      }).toList();
    });
  }

  Future<void> selectDate(BuildContext context, bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        if (isFromDate) {
          fromDate = picked;
        } else {
          toDate = picked;
        }
      });
      filterRecords();
    }
  }

  void clearFilters() {
    setState(() {
      searchQuery = '';
      fromDate = null;
      toDate = null;
      filteredRecords = records;
    });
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
              // Header
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Student Attendance Records',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: () {
                        setState(() => isLoading = true);
                        fetchCheckInOutRecords();
                      },
                    ),
                  ],
                ),
              ),

              // Filter Section
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Colors.white.withOpacity(0.1),
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search by date or type...',
                        prefixIcon: const Icon(Icons.search, color: Colors.white70),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      style: const TextStyle(color: Colors.white),
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value;
                        });
                        filterRecords();
                      },
                    ),
                    const SizedBox(height: 10),

                    // Date Filters
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => selectDate(context, true),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today, color: Colors.white70, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    fromDate == null
                                        ? 'From Date'
                                        : DateFormat('MMM dd, yyyy').format(fromDate!),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () => selectDate(context, false),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today, color: Colors.white70, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    toDate == null
                                        ? 'To Date'
                                        : DateFormat('MMM dd, yyyy').format(toDate!),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white),
                          onPressed: clearFilters,
                          tooltip: 'Clear filters',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Records List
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
                      : filteredRecords.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history_toggle_off,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No attendance records found",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Records will appear here automatically\nwhen your child checks in/out via CCTV",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: filteredRecords.length,
                    itemBuilder: (context, index) {
                      final record = filteredRecords[index];
                      return CheckInOutCard(record: record);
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

class CheckInOutCard extends StatelessWidget {
  final CheckInOutRecord record;

  const CheckInOutCard({Key? key, required this.record}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isCheckIn = record.type.toLowerCase().contains('in');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: isCheckIn
                ? [Colors.green.shade50, Colors.green.shade100]
                : [Colors.orange.shade50, Colors.orange.shade100],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isCheckIn ? Colors.green.shade500 : Colors.orange.shade500,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCheckIn ? Icons.login : Icons.logout,
              color: Colors.white,
              size: 20,
            ),
          ),
          title: Text(
            record.date,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Time: ${record.time}',
                style: TextStyle(
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Record ID: ${record.id}',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isCheckIn ? Colors.green.shade500 : Colors.orange.shade500,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isCheckIn ? "CHECK IN" : "CHECK OUT",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CheckInOutRecord {
  final int id;
  final String date;
  final String time;
  final String type;

  CheckInOutRecord({
    required this.id,
    required this.date,
    required this.time,
    required this.type,
  });

  factory CheckInOutRecord.fromJson(Map<String, dynamic> json) {
    return CheckInOutRecord(
      id: json['id'],
      date: json['date'],
      time: json['time'],
      type: json['type'],
    );
  }
}