import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fluttertoast/fluttertoast.dart';

class ViolenceReportsPage extends StatefulWidget {
  const ViolenceReportsPage({Key? key}) : super(key: key);

  @override
  State<ViolenceReportsPage> createState() => _ViolenceReportsPageState();
}

class _ViolenceReportsPageState extends State<ViolenceReportsPage> {
  List<ViolenceReport> reports = [];
  List<ViolenceReport> filteredReports = [];
  bool isLoading = true;
  String searchQuery = '';
  DateTime? fromDate;
  DateTime? toDate;
  String baseUrl = '';

  @override
  void initState() {
    super.initState();
    fetchViolenceReports();
  }

  Future<void> fetchViolenceReports() async {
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

      setState(() {
        baseUrl = url;
      });

      final urls = Uri.parse("$url/myapp/parent_view_violence/");
      final response = await http.post(
        urls,
        body: {'lid': lid},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'ok') {
          setState(() {
            reports = (data['data'] as List)
                .map((json) => ViolenceReport.fromJson(json))
                .toList();
            filteredReports = reports;
            isLoading = false;
          });
        } else {
          Fluttertoast.showToast(
            msg: data["message"] ?? "Failed to load reports",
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

  void filterReports() {
    setState(() {
      filteredReports = reports.where((report) {
        bool matchesSearch = true;
        bool matchesDateRange = true;

        // Search filter
        if (searchQuery.isNotEmpty) {
          matchesSearch = report.date.toLowerCase().contains(searchQuery.toLowerCase());
        }

        // Date range filter
        if (fromDate != null || toDate != null) {
          try {
            DateTime reportDate = DateFormat('yyyy-MM-dd').parse(report.date);
            if (fromDate != null && reportDate.isBefore(fromDate!)) {
              matchesDateRange = false;
            }
            if (toDate != null && reportDate.isAfter(toDate!)) {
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
      filterReports();
    }
  }

  void clearFilters() {
    setState(() {
      searchQuery = '';
      fromDate = null;
      toDate = null;
      filteredReports = reports;
    });
  }

  void showImageDialog(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(
                          Icons.broken_image,
                          size: 60,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 200,
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Violence Reports'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => isLoading = true);
              fetchViolenceReports();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by date...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (value) {
                searchQuery = value;
                filterReports();
              },
            ),
          ),

          // Date Filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      fromDate == null
                          ? 'From Date'
                          : DateFormat('dd/MM/yyyy').format(fromDate!),
                    ),
                    onPressed: () => selectDate(context, true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      toDate == null
                          ? 'To Date'
                          : DateFormat('dd/MM/yyyy').format(toDate!),
                    ),
                    onPressed: () => selectDate(context, false),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: clearFilters,
                  tooltip: 'Clear Filters',
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Reports List
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredReports.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No violence reports found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Violence reports will appear here',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: fetchViolenceReports,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredReports.length,
                itemBuilder: (context, index) {
                  final report = filteredReports[index];
                  return ViolenceReportCard(
                    report: report,
                    baseUrl: baseUrl,
                    onImageTap: () {
                      showImageDialog('$baseUrl${report.img}');
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ViolenceReportCard extends StatelessWidget {
  final ViolenceReport report;
  final String baseUrl;
  final VoidCallback onImageTap;

  const ViolenceReportCard({
    Key? key,
    required this.report,
    required this.baseUrl,
    required this.onImageTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Date
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.warning_rounded,
                    color: Colors.red,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Violence Report',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            report.date,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'ALERT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Image Section
            GestureDetector(
              onTap: onImageTap,
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    children: [
                      Image.network(
                        '$baseUrl${report.img}',
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image,
                                  size: 50,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Image not available',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.zoom_in,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Tap to view',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ViolenceReport {
  final int id;
  final String date;
  final String img;

  ViolenceReport({
    required this.id,
    required this.date,
    required this.img,
  });

  factory ViolenceReport.fromJson(Map<String, dynamic> json) {
    return ViolenceReport(
      id: json['id'],
      date: json['date'],
      img: json['img'],
    );
  }
}