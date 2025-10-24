import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyChatApp());
}

class MyChatApp extends StatelessWidget {
  const MyChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const MyChatPage(title: 'Chat'),
    );
  }
}

// Model for chat messages
class ChatMessage {
  String messageContent;
  String messageType; // sender or receiver
  String time;

  ChatMessage({
    required this.messageContent,
    required this.messageType,
    required this.time,
  });
}

class MyChatPage extends StatefulWidget {
  const MyChatPage({super.key, required this.title});

  final String title;

  @override
  State<MyChatPage> createState() => _MyChatPageState();
}

class _MyChatPageState extends State<MyChatPage> {
  List<ChatMessage> messages = [];
  TextEditingController teMessage = TextEditingController();
  String authorityName = "";
  String authorityImage = "";
  Timer? _timer;
  bool isLoading = false;
  bool isSending = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    loadAuthorityInfo();
    viewMessages(); // Initial load
    // Refresh messages every 2 seconds
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      viewMessages();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    teMessage.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> loadAuthorityInfo() async {
    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url') ?? '';
      String name = sh.getString('name') ?? '';
      String authorityId = sh.getString('authority_id') ?? '';


      // Get authority details including image
      var response = await http.get(
        Uri.parse('$url/myapp/view_authorities/'),
      );

      if (response.statusCode == 200) {
        var jsonData = json.decode(response.body);
        if (jsonData['status'] == 'ok') {
          List<dynamic> authorities = jsonData['authorities'];

          // Find the specific authority by ID
          var authority = authorities.firstWhere(
                (auth) => auth['id'].toString() == authorityId,
            orElse: () => null,
          );

          if (authority != null) {
            setState(() {
              authorityName = authority['name'] ?? name; // Use API name or fallback to SharedPreferences
            });
          } else {
            print("Authority not found with ID: $authorityId");
            // Fallback to SharedPreferences name
            setState(() {
              authorityName = name.isNotEmpty ? name : "Authority";
            });
          }
        }
      } else {
        // Fallback if API fails
        setState(() {
          authorityName = name.isNotEmpty ? name : "Authority";
        });
      }
    } catch (e) {
      print("Error loading authority info: $e");
      // Fallback to SharedPreferences name
      SharedPreferences sh = await SharedPreferences.getInstance();
      String name = sh.getString('name') ?? '';
      setState(() {
        authorityName = name.isNotEmpty ? name : "Authority";
      });
    }
  }

  // Scroll to bottom
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  // Format time from datetime string
  String _formatTime(String dateTime) {
    try {
      DateTime dt = DateTime.parse(dateTime);
      int hour = dt.hour;
      int minute = dt.minute;
      String period = hour >= 12 ? 'PM' : 'AM';
      hour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      String min = minute < 10 ? '0$minute' : '$minute';
      return '$hour:$min $period';
    } catch (e) {
      return '';
    }
  }

  // Fetch chat messages
  Future<void> viewMessages() async {
    if (isSending) return; // Don't fetch while sending

    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url') ?? '';
      String lid = sh.getString('lid') ?? '';
      String did = sh.getString('authority_id') ?? '';

      if (url.isEmpty || lid.isEmpty || did.isEmpty) {
        print("Missing configuration");
        return;
      }

      var response = await http.post(
        Uri.parse('$url/myapp/user_viewchat/'),
        body: {'from_id': lid, 'to_id': did},
      );

      if (response.statusCode == 200) {
        var jsonData = json.decode(response.body);

        if (jsonData['status'] == 'ok') {
          List<dynamic> arr = jsonData['data'];
          List<ChatMessage> newMessages = [];

          for (var msg in arr) {
            String messageContent = msg['message'] ?? msg['msg'] ?? '';

            if (msg['from'].toString() == lid) {
              newMessages.add(ChatMessage(
                messageContent: messageContent,
                messageType: "sender",
                time: _formatTime(msg['date']),
              ));
            } else {
              newMessages.add(ChatMessage(
                messageContent: messageContent,
                messageType: "receiver",
                time: _formatTime(msg['date']),
              ));
            }
          }

          if (mounted) {
            setState(() {
              messages = newMessages;
              isLoading = false;
            });
            _scrollToBottom();
          }
        }
      }
    } catch (e) {
      print("Error fetching messages: $e");
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Send chat message
  Future<void> sendMessage() async {
    String msgText = teMessage.text.trim();
    if (msgText.isEmpty) return;

    setState(() {
      isSending = true;
    });

    try {
      SharedPreferences sh = await SharedPreferences.getInstance();
      String url = sh.getString('url') ?? '';
      String lid = sh.getString('lid') ?? '';
      String did = sh.getString('authority_id') ?? '';

      if (lid.isEmpty || did.isEmpty) {
        _showErrorSnackBar('User ID or recipient ID is missing');
        return;
      }

      var response = await http.post(
        Uri.parse('$url/myapp/user_sendchat/'),
        body: {
          'from_id': lid,
          'to_id': did,
          'message': msgText
        },
      );

      if (response.statusCode == 200) {
        var jsonData = json.decode(response.body);
        if (jsonData['status'] == 'ok') {
          teMessage.clear();
          await viewMessages(); // Refresh messages
        } else {
          _showErrorSnackBar('Failed to send message: ${jsonData['message']}');
        }
      } else {
        _showErrorSnackBar('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print("Error sending message: $e");
      _showErrorSnackBar('Error sending message: $e');
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 2,
        shadowColor: Colors.black26,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Row(
          children: [
            // Authority Image
            authorityImage.isNotEmpty
                ? CircleAvatar(
              backgroundImage: NetworkImage(authorityImage),
              radius: 20,
            )
                : CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              radius: 20,
              child: const Icon(Icons.person, color: Colors.blue),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  authorityName,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  'Online',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black87),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat messages list
          Expanded(
            child: messages.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 64,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No messages yet',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start the conversation!',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              controller: _scrollController,
              itemCount: messages.length,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              itemBuilder: (context, index) {
                return _buildMessageBubble(messages[index]);
              },
            ),
          ),

          // Input field
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade300,
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextField(
                        controller: teMessage,
                        maxLines: null,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          hintText: "Type a message...",
                          hintStyle: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: isSending ? null : sendMessage,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.shade400,
                            Colors.blue.shade600,
                          ],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.shade300,
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: isSending
                          ? const Padding(
                        padding: EdgeInsets.all(14.0),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    bool isSender = message.messageType == "sender";

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
        isSender ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Flexible(
            child: Container(
              decoration: BoxDecoration(
                gradient: isSender
                    ? LinearGradient(
                  colors: [
                    Colors.blue.shade400,
                    Colors.blue.shade600,
                  ],
                )
                    : null,
                color: isSender ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(isSender ? 20 : 4),
                  bottomRight: Radius.circular(isSender ? 4 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              child: Column(
                crossAxisAlignment: isSender ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    message.messageContent,
                    style: TextStyle(
                      fontSize: 15,
                      color: isSender ? Colors.white : Colors.black87,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message.time,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSender ? Colors.white70 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}