import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:violence_detection/parent_chat_authority.dart';
import 'package:violence_detection/send_complaint.dart';
import 'package:violence_detection/feedback_page.dart';
import 'package:violence_detection/student_outpass_req.dart'; // Import the outpass request page

class ViewAuthoritiesPage extends StatefulWidget {
  const ViewAuthoritiesPage({Key? key}) : super(key: key);

  @override
  State<ViewAuthoritiesPage> createState() => _ViewAuthoritiesPageState();
}

class _ViewAuthoritiesPageState extends State<ViewAuthoritiesPage> {
  List<Map<String, dynamic>> authorities = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAuthorities();
  }

  Future<void> fetchAuthorities() async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString("url") ?? '';
      String imgUrl = sh.getString("img_url") ?? '';

      final response = await http.post(
        Uri.parse("$url/myapp/view_authorities/"),
      );

      if (response.statusCode == 200) {
        var data = json.decode(response.body);
        if (data['status'] == 'ok') {
          List<Map<String, dynamic>> tempList = [];
          for (var item in data['authorities']) {
            tempList.add({
              'id': item['id'].toString(),
              'name': item['name'] ?? '',
              'email': item['email'] ?? '',
              'phone': item['phone'] ?? '',
              'dob': item['dob'] ?? '',
              'place': item['place'] ?? '',
              'img': imgUrl + (item['img'] ?? ''),
            });
          }
          setState(() {
            authorities = tempList;
            isLoading = false;
          });
        } else {
          Fluttertoast.showToast(msg: 'No authorities found');
          setState(() => isLoading = false);
        }
      } else {
        Fluttertoast.showToast(msg: 'Network error: ${response.statusCode}');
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
                    const Text(
                      'Authorities',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // Main Content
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
                      : authorities.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No authorities available',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                      : GridView.builder(
                    padding: const EdgeInsets.all(20.0),
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.8,
                    ),
                    itemCount: authorities.length,
                    itemBuilder: (context, index) {
                      final auth = authorities[index];
                      return AuthorityCard(
                        auth: auth,
                        index: index,
                        onTap: () => _showAuthorityDetails(context, auth),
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

  void _showAuthorityDetails(BuildContext context, Map<String, dynamic> auth) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.8, // Increased height to accommodate extra button
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) {
              return SingleChildScrollView(
                controller: scrollController,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Drag Handle
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      // Profile Image
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.deepPurple.shade100,
                        backgroundImage: auth['img'] != null &&
                            auth['img'].toString().isNotEmpty
                            ? NetworkImage(auth['img'])
                            : null,
                        child: auth['img'] == null ||
                            auth['img'].toString().isEmpty
                            ? Icon(
                          Icons.person,
                          size: 60,
                          color: Colors.deepPurple.shade600,
                        )
                            : null,
                      ),
                      const SizedBox(height: 20),
                      // Name
                      Text(
                        auth['name'],
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      // Details Section
                      _buildDetailRow(Icons.email, 'Email', auth['email']),
                      _buildDetailRow(Icons.phone, 'Phone', auth['phone']),
                      _buildDetailRow(Icons.cake, 'Date of Birth', auth['dob']),
                      _buildDetailRow(
                          Icons.location_on, 'Place', auth['place']),
                      const SizedBox(height: 24),
                      // Action Buttons in 2x2 Grid
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 2.5,
                        children: [
                          // Complaint Button
                          _buildActionButton(
                            icon: Icons.warning,
                            label: 'Complaint',
                            color: Colors.deepPurple.shade600,
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SendComplaintPage(
                                    title: 'Send Complaint',
                                    authorityId: auth['id'],
                                    authorityName: auth['name'],
                                  ),
                                ),
                              );
                            },
                          ),
                          // Chat Button
                          _buildActionButton(
                            icon: Icons.chat,
                            label: 'Chat',
                            color: Colors.indigo.shade600,
                            onPressed: () async {
                              SharedPreferences sh =
                              await SharedPreferences.getInstance();
                              sh.setString("authority_id", auth['id']);
                              sh.setString("name", auth['name']);
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MyChatPage(
                                    title: auth['name'],
                                  ),
                                ),
                              );
                            },
                          ),
                          // Outpass Request Button
                          _buildActionButton(
                            icon: Icons.exit_to_app,
                            label: 'Outpass Request',
                            color: Colors.green.shade600,
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RequestOutpassPage(
                                    authorityId: auth['id'],
                                    authorityName: auth['name'],
                                  ),
                                ),
                              );
                            },
                          ),
                          // Feedback Button
                          _buildActionButton(
                            icon: Icons.star,
                            label: 'Feedback',
                            color: Colors.amber.shade600,
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => FeedbackPage(
                                    authorityId: auth['id'],
                                    authorityName: auth['name'],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.deepPurple.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isNotEmpty ? value : 'Not provided',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AuthorityCard extends StatelessWidget {
  final Map<String, dynamic> auth;
  final int index;
  final VoidCallback onTap;

  const AuthorityCard({
    Key? key,
    required this.auth,
    required this.index,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Number Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '#${index + 1}',
                style: TextStyle(
                  color: Colors.deepPurple.shade600,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Profile Image
            CircleAvatar(
              radius: 40,
              backgroundColor: Colors.deepPurple.shade100,
              backgroundImage:
              auth['img'] != null && auth['img'].toString().isNotEmpty
                  ? NetworkImage(auth['img'])
                  : null,
              child: auth['img'] == null || auth['img'].toString().isEmpty
                  ? Icon(
                Icons.person,
                size: 40,
                color: Colors.deepPurple.shade600,
              )
                  : null,
            ),
            const SizedBox(height: 12),
            // Name
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                auth['name'],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            // Phone
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.phone,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      auth['phone'],
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}