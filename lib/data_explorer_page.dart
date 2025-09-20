import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class DataExplorerPage extends StatefulWidget {
  @override
  _DataExplorerPageState createState() => _DataExplorerPageState();
}

class _DataExplorerPageState extends State<DataExplorerPage> {
  List<ArgoFloat> _argoFloats = [];
  bool _isLoading = true;
  // IMPORTANT: This URL must match the one in chat_page.dart
  // Use 'http://10.0.2.2:8000' for Android Emulator.
  final String _backendBaseUrl = 'http://10.0.2.2:8000';
  // Filters
  String _selectedVariable = "Temperature";
  String _selectedRegion = "Bay of Bengal";
  DateTimeRange _dateRange = DateTimeRange(
    start: DateTime(2023, 1, 1),
    end: DateTime.now(),
  );
  ArgoFloat? _selectedFloat;

  @override
  void initState() {
    super.initState();
    _fetchFloats();
  }

  Future<void> _fetchFloats() async {
    try {
      final response = await http.get(Uri.parse('$_backendBaseUrl/floats'));
      if (mounted) {
        if (response.statusCode == 200) {
          final List<dynamic> floatsJson = json.decode(response.body);
          setState(() {
            _argoFloats = floatsJson.map((json) => ArgoFloat.fromJson(json)).toList();
            _isLoading = false;
          });
        } else {
          setState(() { _isLoading = false; });
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load float data: ${response.statusCode}')));
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() { _isLoading = false; });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error connecting to server: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Ocean Data Explorer"),
        actions: [
          IconButton(
            icon: Icon(Icons.info_outline),
            onPressed: _showInfoDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else
            _buildMap(),
          if (!_isLoading) _buildDataList(),
        ],
      ),
    );
  }

  // Build the filter widgets
  Widget _buildFilters() {
    return Container(
      padding: EdgeInsets.all(12),
      color: Colors.grey[100],
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedVariable,
                  items: ["Temperature", "Salinity", "Oxygen", "Chlorophyll"]
                      .map((var val) => DropdownMenuItem(
                            value: val,
                            child: Text(val),
                          ))
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedVariable = val!;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: "Variable",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedRegion,
                  items: ["Bay of Bengal", "Arabian Sea", "Indian Ocean"]
                      .map((var val) => DropdownMenuItem(
                            value: val,
                            child: Text(val),
                          ))
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedRegion = val!;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: "Region",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final DateTimeRange? picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                      initialDateRange: _dateRange,
                    );
                    if (picked != null) {
                      setState(() {
                        _dateRange = picked;
                      });
                    }
                  },
                  icon: Icon(Icons.calendar_today),
                  label: Text(
                    "${_dateRange.start.day}/${_dateRange.start.month}/${_dateRange.start.year} - "
                    "${_dateRange.end.day}/${_dateRange.end.month}/${_dateRange.end.year}",
                  ),
                ),
              ),
              SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Filters applied!")),
                  );
                },
                child: Text("Apply"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Build the map with corrected parameters
  Widget _buildMap() {
    return SizedBox(
      height: 250,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(0.0, 0.0),  // Corrected: Use `initialCenter`
          initialZoom: 2.0,                 // Corrected: Use `initialZoom`
          onTap: (tapPosition, point) {
            print("Tapped at: ${point.latitude}, ${point.longitude}");
          },
        ),
        children: [
          TileLayer(
            urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
            subdomains: ['a', 'b', 'c'],
          ),
          MarkerLayer(
            markers: _argoFloats
                .map(
                  (float) => Marker(
                    point: LatLng(float.lat, float.lon),
                    child: GestureDetector(  // Corrected: Use `child` instead of `builder`
                      onTap: () {
                        setState(() {
                          _selectedFloat = float;
                        });
                      },
                      child: Icon(
                        Icons.location_on,
                        color: Colors.blue,
                        size: 30,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  // Build the list of Argo floats
  Widget _buildDataList() {
    return Expanded(
      child: ListView.builder(
        itemCount: _argoFloats.isEmpty ? 1 : _argoFloats.length,
        itemBuilder: (context, index) {
          final float = _argoFloats[index];
          return Card(
            margin: EdgeInsets.all(8),
            child: ListTile(
              leading: Icon(Icons.device_hub, color: Colors.blue),
              title: Text(float.name),
              subtitle: Text("Lat: ${float.lat.toStringAsFixed(2)}, Lon: ${float.lon.toStringAsFixed(2)}"),
              trailing: Text(float.lastUpdate.split('T').first), // Show only date part
              onTap: () {
                setState(() {
                  _selectedFloat = float;
                });
              },
            ),
          );
        },
      ),
    );
  }

  // Show info dialog
  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Ocean Data Explorer"),
        content: Text(
          "Explore Argo float data, satellite observations, and oceanographic datasets. "
          "Tap on a float to see detailed measurements and trends.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK"),
          ),
        ],
      ),
    );
  }
}

// Model class for Argo floats
class ArgoFloat {
  final String id;
  final String name;
  final double lat;
  final double lon;
  final String lastUpdate;

  ArgoFloat({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
    required this.lastUpdate,
  });

  factory ArgoFloat.fromJson(Map<String, dynamic> json) {
    return ArgoFloat(
      id: json['platform_number'] ?? 'N/A',
      name: 'Argo Float ${json['platform_number'] ?? 'N/A'}',
      lat: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      lon: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      lastUpdate: json['last_update'] ?? 'N/A',
    );
  }
}
