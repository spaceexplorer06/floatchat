import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

class EducationPage extends StatefulWidget {
  @override
  _EducationPageState createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  // Track completed modules
  final Set<String> _completedModules = {};

  // Current quiz answers
  final Map<String, String?> _quizAnswers = {
    'q1': null,
    'q2': null,
    'q3': null,
  };

  // Video controller (for tutorial videos)
  late YoutubePlayerController _videoController;

  @override
  void initState() {
    super.initState();
    // Initialize with a sample oceanography video
    _videoController = YoutubePlayerController(
      initialVideoId: 'Sab0IGnjbeM', // "What is Oceanography?"
      flags: YoutubePlayerFlags(
        autoPlay: false,
        mute: false,
      ),
    );
  }

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Ocean Science Education"),
        actions: [
          IconButton(
            icon: Icon(Icons.help_outline),
            onPressed: () => _showHelpDialog(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress header
            _buildProgressHeader(),

            // Video tutorial section
            _buildVideoSection(),

            // Learning modules
            _buildModuleCard(
              title: "Introduction to Argo Floats",
              description: "Learn how autonomous Argo floats collect ocean data",
              icon: Icons.device_hub,
              isCompleted: _completedModules.contains('argo_intro'),
              onTap: () => _markModuleComplete('argo_intro'),
            ),

            _buildModuleCard(
              title: "Ocean Temperature Patterns",
              description: "Understand global temperature distribution and trends",
              icon: Icons.thermostat,
              isCompleted: _completedModules.contains('temp_patterns'),
              onTap: () => _markModuleComplete('temp_patterns'),
            ),

            _buildModuleCard(
              title: "Salinity and Ocean Circulation",
              description: "Explore how salinity affects ocean currents",
              icon: Icons.water,
              isCompleted: _completedModules.contains('salinity'),
              onTap: () => _markModuleComplete('salinity'),
            ),

            // Quiz section
            _buildQuizSection(),

            // Glossary section
            _buildGlossarySection(),
          ],
        ),
      ),
    );
  }

  // Progress header widget
  Widget _buildProgressHeader() {
    final int completed = _completedModules.length;
    final int total = 3; // Total modules

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[700]!, Colors.blue[400]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Your Learning Progress",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          LinearProgressIndicator(
            value: completed / total,
            backgroundColor: Colors.white.withOpacity(0.3),
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
          SizedBox(height: 8),
          Text(
            "$completed of $total modules completed",
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  // Video tutorial section
  Widget _buildVideoSection() {
    return Container(
      margin: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              "Video Tutorials",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(
            height: 200,
            child: YoutubePlayer(
              controller: _videoController,
              showVideoProgressIndicator: true,
              progressIndicatorColor: Colors.blue,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              "What is Oceanography?",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          ButtonBar(
            alignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () {
                  // In a real app, this would load a different video
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Loading next video...")),
                  );
                },
                icon: Icon(Icons.video_library, size: 18),
                label: Text("More Videos"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Reusable module card widget
  Widget _buildModuleCard({
    required String title,
    required String description,
    required IconData icon,
    required bool isCompleted,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.blue),
        ),
        title: Text(title),
        subtitle: Text(description),
        trailing: isCompleted
            ? Icon(Icons.check_circle, color: Colors.green)
            : Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  // Quiz section
  Widget _buildQuizSection() {
    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
            "Quick Quiz",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Test your knowledge about oceanography!",
            style: TextStyle(color: Colors.grey[600]),
          ),
          SizedBox(height: 16),

          // Question 1
          _buildQuizQuestion(
            question: "1. What does 'CTD' stand for in oceanography?",
            options: [
              "Current Temperature Depth",
              "Conductivity, Temperature, Depth",
              "Climate Tracking Device",
              "Coral Temperature Detector"
            ],
            selectedOption: _quizAnswers['q1'],
            onSelected: (option) => _quizAnswers['q1'] = option,
            correctAnswer: "Conductivity, Temperature, Depth",
          ),

          // Question 2
          _buildQuizQuestion(
            question: "2. What is the primary purpose of Argo floats?",
            options: [
              "To track marine animals",
              "To measure ocean properties like temperature and salinity",
              "To predict weather on land",
              "To study deep-sea volcanoes"
            ],
            selectedOption: _quizAnswers['q2'],
            onSelected: (option) => _quizAnswers['q2'] = option,
            correctAnswer: "To measure ocean properties like temperature and salinity",
          ),

          // Question 3
          _buildQuizQuestion(
            question: "3. Which ocean current is responsible for warm water moving from the Gulf of Mexico to Europe?",
            options: [
              "Kuroshio Current",
              "Gulf Stream",
              "California Current",
              "Agulhas Current"
            ],
            selectedOption: _quizAnswers['q3'],
            onSelected: (option) => _quizAnswers['q3'] = option,
            correctAnswer: "Gulf Stream",
          ),

          SizedBox(height: 16),
          Center(
            child: ElevatedButton(
              onPressed: () => _checkAnswers(),
              child: Text("Submit Answers"),
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white, backgroundColor: Colors.blue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Reusable quiz question widget
  Widget _buildQuizQuestion({
    required String question,
    required List<String> options,
    required String? selectedOption,
    required Function(String) onSelected,
    required String correctAnswer,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question,
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        SizedBox(height: 8),
        Column(
          children: options
              .map(
                (option) => RadioListTile<String>(
                  title: Text(option),
                  value: option,
                  groupValue: selectedOption,
                  onChanged: (value) => onSelected(value!),
                  activeColor: Colors.blue,
                ),
              )
              .toList(),
        ),
        if (selectedOption != null)
          Text(
            selectedOption == correctAnswer
                ? "✓ Correct!"
                : "✗ Incorrect. The correct answer is: $correctAnswer",
            style: TextStyle(
              color: selectedOption == correctAnswer ? Colors.green : Colors.red,
              fontSize: 12,
            ),
          ),
        SizedBox(height: 12),
      ],
    );
  }

  // Glossary section
  Widget _buildGlossarySection() {
    final Map<String, String> glossary = {
      "Argo Float": "Autonomous profiling float that measures ocean temperature, salinity, and other properties.",
      "CTD": "Instrument that measures Conductivity, Temperature, and Depth in the ocean.",
      "Salinity": "Measure of the concentration of dissolved salts in seawater.",
      "Thermocline": "Layer in a body of water where temperature changes rapidly with depth.",
      "Upwelling": "Process where deep, cold water rises toward the surface.",
      "El Niño": "Climate pattern that describes unusual warming of surface waters in the eastern tropical Pacific Ocean.",
    };

    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
            "Oceanography Glossary",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Key terms and their definitions",
            style: TextStyle(color: Colors.grey[600]),
          ),
          SizedBox(height: 16),
          ...glossary.entries.map(
            (entry) => ExpansionTile(
              title: Text(
                entry.key,
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(entry.value),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Mark a module as complete
  void _markModuleComplete(String moduleId) {
    setState(() {
      _completedModules.add(moduleId);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Module marked as complete!")),
    );
  }

  // Check quiz answers
  void _checkAnswers() {
    int correct = 0;
    if (_quizAnswers['q1'] == "Conductivity, Temperature, Depth") correct++;
    if (_quizAnswers['q2'] == "To measure ocean properties like temperature and salinity") correct++;
    if (_quizAnswers['q3'] == "Gulf Stream") correct++;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Quiz Results"),
        content: Text("You got $correct out of 3 questions correct!"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK"),
          ),
        ],
      ),
    );
  }

  // Show help dialog
  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Education Center Help"),
        content: Text(
          "This section helps you learn about oceanography and Argo floats. "
          "Complete modules, watch videos, and take quizzes to test your knowledge. "
          "Tap on any module to mark it as complete.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Got it!"),
          ),
        ],
      ),
    );
  }
}
