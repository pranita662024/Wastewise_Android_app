import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ChatbotPage extends StatefulWidget {
  const ChatbotPage({super.key});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // For the UI to display bubbles
  final List<Map<String, dynamic>> _messages = [];
  
  // For Groq to remember the conversation history
  final List<Map<String, String>> _apiMessages = [];
  
  bool _isLoading = false;

  // 🔐 Paste your Groq API key here! (Starts with 'gsk_')
  static const String apiKey = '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';
  
  // Groq's API Endpoint
  static const String apiUrl = 'https://api.groq.com/openai/v1/chat/completions';

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  void _initializeChat() {
    // 1. Give Groq its secret WasteWise instructions
    _apiMessages.add({
      "role": "system",
      "content": "You are the WasteWise eco-assistant. Answer briefly and kindly about recycling, waste management, and sustainability in India. Use emojis occasionally."
    });

    // 2. Show the welcome message in the UI
    _messages.add({
      'text': "Hi! I'm your WasteWise Assistant 🌿\nAsk me anything about recycling!",
      'isUser': false,
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // 1. Add user message to UI and API history
    setState(() {
      _messages.add({'text': text, 'isUser': true});
      _isLoading = true;
    });
    
    _apiMessages.add({"role": "user", "content": text});
    _controller.clear();
    _scrollToBottom();

    // 2. Call the Groq API
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          "model": "llama-3.1-8b-instant", // The blazing fast Llama 3 model!
          "messages": _apiMessages,
          "temperature": 0.7, // Controls how creative the bot is (0.0 to 2.0)
        }),
      );

      // 3. Handle the response
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final reply = data['choices'][0]['message']['content'].toString().trim();

        setState(() {
          _messages.add({'text': reply, 'isUser': false});
        });
        
        // Save the bot's reply to the API history so it remembers the chat
        _apiMessages.add({"role": "assistant", "content": reply});
        
      } else {
        // If Groq throws an error, print it to the debug console
        debugPrint("Groq API Error: ${response.body}");
        throw Exception("API returned ${response.statusCode}");
      }
      
    } catch (e) {
      debugPrint("App Error: $e");
      setState(() {
        _messages.add({
          'text': "⚠️ Connection error. Please check your internet and API key.",
          'isUser': false
        });
        // Remove the failed message from API history so it doesn't get confused
        _apiMessages.removeLast(); 
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1C1C),
        foregroundColor: Colors.white,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            CircleAvatar(
              backgroundColor: Colors.lightGreenAccent,
              radius: 16,
              child: Icon(Icons.eco, color: Colors.black, size: 20),
            ),
            SizedBox(width: 12),
            Text("WasteWise Assistant", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return _buildMessageBubble(msg['text'], msg['isUser']);
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(color: Colors.lightGreenAccent),
            ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isUser ? Colors.lightGreenAccent : const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(16),
          border: isUser ? null : Border.all(color: Colors.white10),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isUser ? Colors.black : Colors.white,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(10),
      color: const Color(0xFF1C1C1C),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Ask about recycling...",
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: Colors.black,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Colors.lightGreenAccent,
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.black),
                onPressed: _isLoading ? null : _sendMessage,
              ),
            )
          ],
        ),
      ),
    );
  }
}