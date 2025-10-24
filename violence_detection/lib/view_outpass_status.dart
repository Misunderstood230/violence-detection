import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ViewOutpassStatusPage extends StatefulWidget {
  const ViewOutpassStatusPage({super.key});

  @override
  State<ViewOutpassStatusPage> createState() => _ViewOutpassStatusPageState();
}

class _ViewOutpassStatusPageState extends State<ViewOutpassStatusPage> {
  List<Map<String, dynamic>> outpassRequests = [];
  List<Map<String, dynamic>> filteredRequests = [];
  bool isLoading = true;
  bool isRefreshing = false;

  // Filter options
  String selectedFilter = 'All';
  final List<String> filterOptions = [
    'All',
    'Last 5',
    'Last 10',
    'Last 20',
    'Last 30',
    'Last 50',

  ];

  @override
  void initState() {
    super.initState();
    _loadOutpassRequests();
  }

  Future<void> _loadOutpassRequests() async {
    setState(() => isLoading = true);
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url') ?? '';
      String lid = sh.getString('lid') ?? '';

      final apiUrl = Uri.parse('$url/myapp/parent_view_outpass/');
      final response = await http.post(apiUrl, body: {'lid': lid});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'ok') {
          setState(() {
            outpassRequests = List<Map<String, dynamic>>.from(data['outpass']);
            _applyFilter(selectedFilter);
            isLoading = false;
            isRefreshing = false;
          });
        } else {
          setState(() {
            isLoading = false;
            isRefreshing = false;
          });
          Fluttertoast.showToast(msg: data['message'] ?? 'Failed to load requests');
        }
      } else {
        setState(() {
          isLoading = false;
          isRefreshing = false;
        });
        Fluttertoast.showToast(msg: 'Network error: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        isRefreshing = false;
      });
      Fluttertoast.showToast(msg: 'Error loading outpass requests: $e');
    }
  }

  void _applyFilter(String filter) {
    setState(() {
      selectedFilter = filter;

      switch (filter) {
        case 'Last 5':
          filteredRequests = outpassRequests.take(5).toList();
          break;
        case 'Last 10':
          filteredRequests = outpassRequests.take(10).toList();
          break;
        case 'Last 20':
          filteredRequests = outpassRequests.take(20).toList();
          break;
        case 'Last 30':
          filteredRequests = outpassRequests.take(30).toList();
          break;
        case 'Last 50':
          filteredRequests = outpassRequests.take(50).toList();
          break;

        case 'All':
        default:
          filteredRequests = List.from(outpassRequests);
          break;
      }
    });
  }

  Color _getStatusColor(String status) {
    switch (status.toString().toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toString().toLowerCase()) {
      case 'approved':
        return Icons.check_circle;
      case 'rejected':
        return Icons.cancel;
      default:
        return Icons.access_time;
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
        title: const Text('Outpass Status'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => isRefreshing = true);
              _loadOutpassRequests();
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Filter Section
          _buildFilterSection(),
          // List Section
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadOutpassRequests,
              child: filteredRequests.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_outlined,
                        size: 80, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No Outpass Requests',
                      style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Submit a request to see status here',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: const Text('Request Outpass'),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredRequests.length,
                itemBuilder: (context, index) {
                  return _buildOutpassCard(filteredRequests[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Show:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filterOptions.map((filter) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(filter),
                    selected: selectedFilter == filter,
                    onSelected: (bool selected) {
                      if (selected) {
                        _applyFilter(filter);
                      }
                    },
                    backgroundColor: Colors.grey[200],
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      color: selectedFilter == filter ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Showing ${filteredRequests.length} of ${outpassRequests.length} requests',
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutpassCard(Map<String, dynamic> outpass) {
    final status = outpass['status'].toString();
    final statusColor = _getStatusColor(status);
    final statusIcon = _getStatusIcon(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    outpass['student_name'] ?? 'Student',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      const SizedBox(width: 6),
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow(Icons.calendar_today, 'Date', outpass['date'] ?? ''),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.schedule, 'Time',
                '${outpass['fromtime'] ?? ''} - ${outpass['totime'] ?? ''}'),
            if (outpass['authority_name'] != null &&
                outpass['authority_name'] != 'Not Assigned') ...[
              const SizedBox(height: 8),
              _buildInfoRow(
                  Icons.person, 'Authority', outpass['authority_name']),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            color: Colors.grey[700],
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: Colors.grey[700]),
          ),
        ),
      ],
    );
  }
}