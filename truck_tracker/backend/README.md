# Location Tracking Backend

A Python Flask backend service for real-time location tracking of multiple devices.

## Features

- **Real-time Location Updates**: POST endpoint to receive device location data
- **Location Retrieval**: GET endpoints to fetch location data with filtering options
- **Multi-device Support**: Track multiple devices simultaneously
- **Memory Management**: Automatic cleanup to prevent memory overflow
- **CORS Enabled**: Cross-origin requests supported for web/mobile apps
- **Comprehensive Error Handling**: Proper HTTP status codes and error messages
- **Logging**: Detailed logging for debugging and monitoring
- **Production Ready**: Clean code structure with proper error handling

## Installation

1. **Install Python Dependencies**:
   ```bash
   pip install -r requirements.txt
   ```

2. **Run the Server**:
   ```bash
   python app.py
   ```

The server will start on `http://0.0.0.0:5000`

## API Endpoints

### 1. Health Check
- **GET** `/health`
- **Description**: Check if the service is running
- **Response**: Service status and statistics

### 2. Update Location
- **POST** `/update_location`
- **Description**: Send device location data
- **Request Body**:
  ```json
  {
    "device_id": "truck_001",
    "lat": 40.7128,
    "lng": -74.0060,
    "timestamp": "2024-01-15T10:30:00",
    "accuracy": 5.0,
    "speed": 25.5,
    "altitude": 100.0
  }
  ```
- **Required Fields**: `device_id`, `lat`, `lng`
- **Optional Fields**: `timestamp`, `accuracy`, `speed`, `altitude`

### 3. Get All Locations
- **GET** `/get_locations`
- **Description**: Fetch locations for all devices
- **Query Parameters**:
  - `device_id` (optional): Filter by specific device
  - `limit` (optional): Max locations per device (default: 100, max: 1000)
  - `since` (optional): ISO 8601 timestamp to filter locations from

### 4. Get Device Locations
- **GET** `/get_device_locations/<device_id>`
- **Description**: Fetch locations for a specific device
- **Query Parameters**:
  - `limit` (optional): Max locations to return (default: 100, max: 1000)
  - `since` (optional): ISO 8601 timestamp to filter locations from

### 5. Clear Device Locations
- **DELETE** `/clear_device_locations/<device_id>`
- **Description**: Remove all locations for a specific device

### 6. Clear All Locations
- **DELETE** `/clear_all_locations`
- **Description**: Remove all locations for all devices

## Usage Examples

### Update Location (Flutter/Dart)
```dart
import 'package:http/http.dart' as http;
import 'dart:convert';

Future<void> updateLocation({
  required String deviceId,
  required double latitude,
  required double longitude,
  double? accuracy,
  double? speed,
  double? altitude,
}) async {
  final url = Uri.parse('http://your-server:5000/update_location');
  
  final response = await http.post(
    url,
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'device_id': deviceId,
      'lat': latitude,
      'lng': longitude,
      'accuracy': accuracy,
      'speed': speed,
      'altitude': altitude,
    }),
  );
  
  if (response.statusCode == 200) {
    print('Location updated successfully');
  } else {
    print('Error updating location: ${response.body}');
  }
}
```

### Get Locations (Flutter/Dart)
```dart
Future<Map<String, dynamic>> getLocations({
  String? deviceId,
  int limit = 100,
  String? since,
}) async {
  final queryParams = <String, String>{};
  if (deviceId != null) queryParams['device_id'] = deviceId;
  if (limit != 100) queryParams['limit'] = limit.toString();
  if (since != null) queryParams['since'] = since;
  
  final url = Uri.parse('http://your-server:5000/get_locations')
      .replace(queryParameters: queryParams);
  
  final response = await http.get(url);
  
  if (response.statusCode == 200) {
    return jsonDecode(response.body);
  } else {
    throw Exception('Failed to get locations: ${response.body}');
  }
}
```

### Python Client Example
```python
import requests
import json
from datetime import datetime

# Update location
def update_location(device_id, lat, lng, accuracy=None, speed=None, altitude=None):
    url = "http://localhost:5000/update_location"
    data = {
        "device_id": device_id,
        "lat": lat,
        "lng": lng,
        "accuracy": accuracy,
        "speed": speed,
        "altitude": altitude
    }
    
    response = requests.post(url, json=data)
    return response.json()

# Get locations
def get_locations(device_id=None, limit=100, since=None):
    url = "http://localhost:5000/get_locations"
    params = {"limit": limit}
    if device_id:
        params["device_id"] = device_id
    if since:
        params["since"] = since
    
    response = requests.get(url, params=params)
    return response.json()

# Example usage
if __name__ == "__main__":
    # Update location
    result = update_location("truck_001", 40.7128, -74.0060, accuracy=5.0)
    print("Update result:", result)
    
    # Get all locations
    locations = get_locations(limit=50)
    print("Locations:", locations)
```

## Data Structure

### Location Entry
```json
{
  "device_id": "string",
  "lat": "float (-90 to 90)",
  "lng": "float (-180 to 180)",
  "timestamp": "ISO 8601 string",
  "accuracy": "float (optional)",
  "speed": "float (optional)",
  "altitude": "float (optional)"
}
```

### Response Format
All API responses follow this structure:
```json
{
  "status": "success|error",
  "message": "Human readable message",
  "data": {
    // Response specific data
  }
}
```

## Error Handling

The API returns appropriate HTTP status codes:
- **200**: Success
- **400**: Bad Request (validation errors)
- **404**: Not Found (device not found)
- **405**: Method Not Allowed
- **500**: Internal Server Error

## Configuration

### Memory Management
- Maximum locations per device: 1000 (configurable via `MAX_LOCATIONS_PER_DEVICE`)
- Automatic cleanup of old locations when limit is exceeded

### CORS
- All origins allowed (`*`)
- All HTTP methods supported
- All headers allowed

## Production Considerations

1. **Database Integration**: Replace in-memory storage with a database (PostgreSQL, MongoDB, etc.)
2. **Authentication**: Add API key or JWT authentication
3. **Rate Limiting**: Implement rate limiting to prevent abuse
4. **Monitoring**: Add metrics collection and health monitoring
5. **Load Balancing**: Use multiple instances behind a load balancer
6. **SSL/TLS**: Enable HTTPS in production

## Testing

### Test with curl
```bash
# Health check
curl http://localhost:5000/health

# Update location
curl -X POST http://localhost:5000/update_location \
  -H "Content-Type: application/json" \
  -d '{"device_id": "test_device", "lat": 40.7128, "lng": -74.0060}'

# Get locations
curl http://localhost:5000/get_locations

# Get specific device locations
curl http://localhost:5000/get_device_locations/test_device
```

## Logging

The service logs all operations with timestamps:
- Location updates
- API requests
- Errors and exceptions
- Memory cleanup operations

## License

This project is open source and available under the MIT License.
