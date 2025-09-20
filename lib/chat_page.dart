import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ChatPage extends StatefulWidget {
  @override
  _ChatPageState createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  // --- Configuration ---
  // IMPORTANT: Replace with the correct IP address for your backend.
  // - If running the Flutter app on the same PC (web/desktop): use 'localhost' or '127.0.0.1'
  // - If running on an Android Emulator (the default for development): use '10.0.2.2'
  // - If running on a physical phone on the same Wi-Fi: use your computer's local network IP (e.g., '192.168.1.10')
  final String _backendBaseUrl = 'http://10.0.2.2:8000';

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [
    ChatMessage(
      text: "Hello! I'm your ocean data assistant. Ask me anything about ARGO floats, temperature trends, salinity data, or oceanographic patterns.",
      isUser: false,
      timestamp: DateTime.now(),
    ),
  ];

  bool _isTyping = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
        child: Column(
          children: [
            // Chat suggestions header
            Container(
              height: 100,
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Quick Questions',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Container(
                    height: 60,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _buildSuggestionChip('Indian Ocean temperature last 10 years'),
                        _buildSuggestionChip('Show SST anomalies for 2016 El Niño'),
                        _buildSuggestionChip('Ocean pH trends in Pacific'),
                        _buildSuggestionChip('Compare Atlantic vs Pacific salinity'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            Divider(height: 1),
            
            // Chat messages
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.all(16),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length && _isTyping) {
                    return _buildTypingIndicator();
                  }
                  return _buildMessageBubble(_messages[index]);
                },
              ),
            ),
            
            // Message input
            _buildMessageInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChip(String text) {
    return Container(
      margin: EdgeInsets.only(right: 8),
      constraints: const BoxConstraints(maxWidth: 220), // Constrain the chip itself
      child: ActionChip(
        label: Text(
          text,
          style: const TextStyle(fontSize: 12),
          overflow: TextOverflow.ellipsis,
        ),
        onPressed: () {
          _messageController.text = text;
          _sendMessage();
        },
        backgroundColor: Color(0xFF1565C0).withOpacity(0.1),
        labelStyle: TextStyle(color: Color(0xFF1565C0)),
        side: BorderSide(color: const Color(0xFF1565C0).withOpacity(0.3)),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: message.isUser 
            ? MainAxisAlignment.end 
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF1565C0),
              child: Icon(Icons.smart_toy, color: Colors.white, size: 16),
            ),
            SizedBox(width: 8),
          ],
          
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: message.isUser 
                    ? const Color(0xFF1565C0) 
                    : Colors.grey[100],
                borderRadius: BorderRadius.circular(16).copyWith(
                  bottomLeft: message.isUser 
                      ? Radius.circular(16) 
                      : Radius.circular(4),
                  bottomRight: message.isUser 
                      ? Radius.circular(4) 
                      : Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: message.isUser ? Colors.white : Colors.black87,
                      fontSize: 15,
                    ),
                  ),
                if (message.chartData != null) ...[
                  SizedBox(height: 12),
                  _buildChartSection(message.chartData!),
                ],
                  SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      color: message.isUser 
                          ? Colors.white.withOpacity(0.7)
                          : Colors.grey[500],
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          if (message.isUser) ...[
            SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey[300],
              child: Icon(Icons.person, color: Colors.grey[600], size: 16),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return _TypingIndicator();
  }

  Widget _buildChartSection(Map<String, dynamic> chartData) {
    final String title = chartData['title'] ?? 'Chart';
    final String yAxisLabel = chartData['y_axis_label'] ?? '';
    final List<FlSpot> spots = (chartData['spots'] as List<dynamic>).map((spot) {
      return FlSpot(
        (spot['x'] as num).toDouble(), 
        (spot['y'] as num).toDouble()
      );
    }).toList();

    // Determine min/max for chart bounds
    final double minX = spots.map((s) => s.x).reduce((a, b) => a < b ? a : b);
    final double maxX = spots.map((s) => s.x).reduce((a, b) => a > b ? a : b);
    final double minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    final double maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final double yRange = (maxY - minY) * 0.2; // Add some padding

    return Container(
      margin: EdgeInsets.only(top: 8),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      yAxisLabel,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () {},
                    icon: Icon(Icons.fullscreen, size: 20),
                    tooltip: 'Expand',
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: Icon(Icons.download, size: 20),
                    tooltip: 'Download',
                  ),
                ],
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          Container(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: (maxY - minY) / 5,
                  verticalInterval: (maxX - minX) / 5,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withOpacity(0.2),
                      strokeWidth: 1,
                    );
                  },
                  getDrawingVerticalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withOpacity(0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 2,
                      getTitlesWidget: (value, meta) { // Simplified for example
                        return Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text( 
                            value.toInt().toString(),
                            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: (maxY - minY) / 4,
                      getTitlesWidget: (value, meta) {
                        return Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Text( 
                            value.toStringAsFixed(1),
                            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                minX: minX,
                maxX: maxX,
                minY: minY - yRange,
                maxY: maxY + yRange,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: const Color(0xFF1565C0),
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: Color(0xFF1565C0),
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF1565C0).withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.blue[700]),
                    SizedBox(width: 8),
                    Text(
                      'Data Provenance',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.blue[700],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Source: Satellite SST • Time range: 2016-2024 • Spatial bounds: Bay of Bengal',
                        style: TextStyle(fontSize: 11, color: Colors.blue[600]),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: 'Ask about ocean data, ARGO floats, or climate...',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  hintStyle: TextStyle(color: Colors.grey[500]),
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
          ),
          SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              onPressed: () {
                // Voice input functionality
              },
              icon: Icon(Icons.mic_outlined),
              color: Colors.grey[600],
              tooltip: 'Voice input',
            ),
          ),
          SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1565C0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              onPressed: _sendMessage,
              icon: Icon(Icons.send_rounded),
              color: Colors.white,
              tooltip: 'Send message',
            ),
          ),
        ],
      ),
    );
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isNotEmpty) {
      setState(() {
        _messages.add(ChatMessage(
          text: _messageController.text.trim(),
          isUser: true,
          timestamp: DateTime.now(),
        ));
        _isTyping = true;
      });
      
      String userMessage = _messageController.text.trim();
      _messageController.clear();
      
      // Scroll to bottom
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
      
      // Call the backend
      try {
        final response = await http.post(
          Uri.parse('$_backendBaseUrl/chat'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'message': userMessage}),
        );

        if (response.statusCode == 200) {
          final responseBody = json.decode(response.body);
          setState(() {
            _isTyping = false;
            _messages.add(ChatMessage(
              text: responseBody['text'],
              isUser: false,
              timestamp: DateTime.now(),
              chartData: responseBody['chart_data'],
            ));
          });
        } else {
          _showErrorResponse('Error: ${response.statusCode}');
        }
      } catch (e) {
        _showErrorResponse('Error: Could not connect to the server. Is it running?');
      } finally {
        setState(() {
          _isTyping = false;
        });
        // Scroll to bottom again
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        });
      }
    }
  }

  void _showErrorResponse(String errorText) {
    setState(() {
      _messages.add(ChatMessage(
        text: errorText,
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
  } 

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final Map<String, dynamic>? chartData;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.chartData,
    required this.timestamp,
  });
}

class _TypingIndicator extends StatefulWidget {
  @override
  __TypingIndicatorState createState() => __TypingIndicatorState();
}

class __TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 16,
            backgroundColor: Color(0xFF1565C0),
            child: Icon(Icons.smart_toy, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: _buildDot(index),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    final animation = _controller.drive(
      Tween(begin: 0.0, end: 1.0).chain(
        CurveTween(
          curve: Interval(
            0.1 * index,
            0.5 + 0.1 * index,
            curve: Curves.decelerate,
          ),
        ),
      ),
    );

    return FadeTransition(
      opacity: animation,
      child: const SizedBox(
        width: 8,
        height: 8,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFF1565C0),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}