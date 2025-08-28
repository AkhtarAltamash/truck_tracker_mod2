import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';

class NetworkConfigScreen extends StatefulWidget {
  const NetworkConfigScreen({super.key});

  @override
  State<NetworkConfigScreen> createState() => _NetworkConfigScreenState();
}

class _NetworkConfigScreenState extends State<NetworkConfigScreen> {
  final ApiService _apiService = ApiService();
  final LocationService _locationService = LocationService();
  final TextEditingController _urlController = TextEditingController();
  
  bool _isTesting = false;
  bool _isConnected = false;
  Map<String, dynamic>? _networkInfo;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _urlController.text = _apiService.baseUrl;
    _loadCurrentStatus();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentStatus() async {
    final status = _apiService.getNetworkStatus();
    setState(() {
      _isConnected = status['isConnected'] ?? false;
    });
  }

  Future<void> _runComprehensiveDiagnostics() async {
    print('🔍 NetworkConfigScreen: Starting comprehensive diagnostics...');
    
    try {
      final diagnostics = await _apiService.testConnectionWithDiagnostics();
      print('🔍 NetworkConfigScreen: Got diagnostics: $diagnostics');
      
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Connection Diagnostics'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDiagnosticRow('Timestamp', diagnostics['timestamp'] ?? 'N/A'),
                  _buildDiagnosticRow('Base URL', diagnostics['baseUrl'] ?? 'N/A'),
                  _buildDiagnosticRow('Connectivity', diagnostics['connectivity'] ?? 'N/A'),
                  _buildDiagnosticRow('Has Internet', diagnostics['hasInternet']?.toString() ?? 'N/A'),
                  _buildDiagnosticRow('Can Reach Backend', diagnostics['canReachBackend']?.toString() ?? 'N/A'),
                  _buildDiagnosticRow('Success', diagnostics['success']?.toString() ?? 'N/A'),
                  if (diagnostics['error'] != null) ...[
                    const SizedBox(height: 8),
                    _buildDiagnosticRow('Error Type', diagnostics['errorType'] ?? 'N/A'),
                    _buildDiagnosticRow('Error Message', diagnostics['error'] ?? 'N/A'),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      print('🔍 NetworkConfigScreen: Error running diagnostics: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Diagnostics failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildDiagnosticRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _testConnection() async {
    print('🌐 NetworkConfigScreen: Starting connection test...');
    setState(() {
      _isTesting = true;
      _errorMessage = null;
      _networkInfo = null;
    });

    try {
      print('🌐 NetworkConfigScreen: Calling _apiService.testBackendConnection()');
      final networkInfo = await _apiService.testBackendConnection();
      print('🌐 NetworkConfigScreen: Got response: $networkInfo');
      
      if (networkInfo != null) {
        print('🌐 NetworkConfigScreen: Connection successful!');
        setState(() {
          _isConnected = true;
          _networkInfo = networkInfo;
          _errorMessage = null;
        });
        
        // Update the URL controller with the working URL
        _urlController.text = _apiService.baseUrl;
        
        // Update location service
        _locationService.updateBackendUrl(_apiService.baseUrl);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Backend connected successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        print('🌐 NetworkConfigScreen: Connection failed: ${_apiService.lastError}');
        setState(() {
          _isConnected = false;
          _errorMessage = _apiService.lastError ?? 'Connection failed';
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Backend connection failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('🌐 NetworkConfigScreen: Error during connection test: $e');
      setState(() {
        _isConnected = false;
        _errorMessage = 'Error: $e';
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Connection test error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isTesting = false;
      });
    }
  }

  Future<void> _updateUrl() async {
    final newUrl = _urlController.text.trim();
    if (newUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid URL'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Validate URL format
    if (!newUrl.startsWith('http://') && !newUrl.startsWith('https://')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('URL must start with http:// or https://'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Update the API service
    _apiService.updateBaseUrl(newUrl);
    _locationService.updateBackendUrl(newUrl);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('URL updated to: $newUrl'),
          backgroundColor: Colors.blue,
        ),
      );
    }

    // Test the new connection
    await _testConnection();
  }

  Future<void> _resetToDefault() async {
    _apiService.resetConnection();
    _locationService.updateBackendUrl(_apiService.baseUrl);
    _urlController.text = _apiService.baseUrl;
    
    setState(() {
      _isConnected = false;
      _networkInfo = null;
      _errorMessage = null;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reset to default configuration'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Network Configuration'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Connection Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isConnected ? Icons.wifi : Icons.wifi_off,
                          color: _isConnected ? Colors.green : Colors.red,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Backend Status',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isConnected ? 'Connected' : 'Disconnected',
                      style: TextStyle(
                        color: _isConnected ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_networkInfo != null) ...[
                      const SizedBox(height: 8),
                      Text('Base URL: ${_apiService.baseUrl}'),
                      Text('Local IP: ${_networkInfo!['local_ip']}'),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // URL Configuration Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backend URL',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _urlController,
                      decoration: const InputDecoration(
                        hintText: 'http://192.168.1.100:5000',
                        border: OutlineInputBorder(),
                        labelText: 'Server URL',
                      ),
                      keyboardType: TextInputType.url,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _updateUrl,
                            child: const Text('Update URL'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _resetToDefault,
                            child: const Text('Reset'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Test Connection Button
            ElevatedButton.icon(
              onPressed: _isTesting ? null : _testConnection,
              icon: _isTesting 
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.wifi_find),
              label: Text(_isTesting ? 'Testing...' : 'Test Connection'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Comprehensive Diagnostics Button
            OutlinedButton.icon(
              onPressed: _isTesting ? null : _runComprehensiveDiagnostics,
              icon: const Icon(Icons.bug_report),
              label: const Text('Run Diagnostics'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Find Computer IP Button
            OutlinedButton.icon(
              onPressed: _isTesting ? null : _showComputerIPHelp,
              icon: const Icon(Icons.computer),
              label: const Text('Find Computer IP'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Error Message
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error, color: Colors.red.shade600),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 16),
            
            // Network Information
            if (_networkInfo != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Network Information',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow('Access URL', _networkInfo!['access_url']),
                      _buildInfoRow('Local IP', _networkInfo!['local_ip']),
                      _buildInfoRow('Port', _networkInfo!['port'].toString()),
                    ],
                  ),
                ),
              ),
            ],
            
            const Spacer(),
            
            // Help Text
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: Colors.blue.shade600),
                      const SizedBox(width: 8),
                      Text(
                        'Connection Help',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Make sure your phone and computer are on the same WiFi network\n'
                    '• Use the computer\'s local IP address (e.g., 192.168.1.100)\n'
                    '• The Flask backend must be running on port 5000\n'
                    '• Check Windows Firewall settings if connection fails',
                    style: TextStyle(color: Colors.blue.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(value),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 16),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: value));
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('$label copied to clipboard'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Show computer IP help
  void _showComputerIPHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Find Your Computer\'s IP Address'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'To connect your phone to the Flask backend, you need your computer\'s local IP address:',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 16),
              Text(
                '📱 On Windows:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text('1. Open Command Prompt (cmd)'),
              Text('2. Type: ipconfig'),
              Text('3. Look for "IPv4 Address" under your WiFi adapter'),
              Text('4. It will look like: 192.168.1.xxx'),
              SizedBox(height: 8),
              Text(
                '📱 On Mac/Linux:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text('1. Open Terminal'),
              Text('2. Type: ifconfig (Mac) or ip addr (Linux)'),
              Text('3. Look for "inet" followed by your local IP'),
              SizedBox(height: 16),
              Text(
                '🔧 Then in your Flask backend:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text('1. Use that IP instead of 172.16.106.94'),
              Text('2. Make sure both devices are on same WiFi'),
              Text('3. Check if firewall allows port 5000'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }
}
