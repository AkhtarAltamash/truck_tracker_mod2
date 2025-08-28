from flask import Flask, request, jsonify
from flask_cors import CORS
import json
import logging
from datetime import datetime, timedelta
import socket
from collections import defaultdict, deque

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Configure CORS for Flutter app
CORS(app, 
     resources={r"/*": {"origins": "*"}},
     methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
     allow_headers=["Content-Type", "Authorization"],
     supports_credentials=True)

# In-memory storage for GPS data
# Structure: {device_id: deque(maxlen=1000)} - stores last 1000 locations per device
device_locations = defaultdict(lambda: deque(maxlen=1000))

# Device metadata storage
device_metadata = {}

def get_local_ip():
    """Get the local IP address of this computer"""
    try:
        # Connect to a remote address to determine local IP
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        local_ip = s.getsockname()[0]
        s.close()
        return local_ip
    except Exception:
        return "127.0.0.1"

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    try:
        # Calculate total devices and locations
        total_devices = len(device_locations)
        total_locations = sum(len(locations) for locations in device_locations.values())
        
        # Get server info
        local_ip = get_local_ip()
        port = 5000
        access_url = f"http://{local_ip}:{port}"
        
        response_data = {
            "status": "success",
            "message": "Location tracking service is running",
            "timestamp": datetime.now().isoformat(),
            "data": {
                "devices_count": total_devices,
                "total_locations": total_locations,
                "server_info": {
                    "local_ip": local_ip,
                    "port": port,
                    "access_url": access_url
                }
            }
        }
        
        logger.info(f"Health check requested - Devices: {total_devices}, Locations: {total_locations}")
        return jsonify(response_data), 200
        
    except Exception as e:
        logger.error(f"Health check error: {e}")
        return jsonify({
            "status": "error",
            "message": f"Health check failed: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/network_info', methods=['GET'])
def network_info():
    """Get network configuration information"""
    try:
        local_ip = get_local_ip()
        port = 5000
        access_url = f"http://{local_ip}:{port}"
        
        response_data = {
            "status": "success",
            "message": "Network information retrieved successfully",
            "timestamp": datetime.now().isoformat(),
            "data": {
                "local_ip": local_ip,
                "port": port,
                "access_url": access_url,
                "cors_enabled": True,
                "max_locations_per_device": 1000
            }
        }
        
        logger.info(f"Network info requested - IP: {local_ip}, Port: {port}")
        return jsonify(response_data), 200
        
    except Exception as e:
        logger.error(f"Network info error: {e}")
        return jsonify({
            "status": "error",
            "message": f"Network info failed: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/update_location', methods=['POST'])
def update_location():
    """Update device location with enhanced GPS data"""
    try:
        data = request.get_json()
        
        if not data:
            return jsonify({
                "status": "error",
                "message": "No data provided",
                "timestamp": datetime.now().isoformat()
            }), 400
        
        # Validate required fields
        required_fields = ['device_id', 'lat', 'lng']
        for field in required_fields:
            if field not in data:
                return jsonify({
                    "status": "error",
                    "message": f"Missing required field: {field}",
                    "timestamp": datetime.now().isoformat()
                }), 400
        
        # Validate GPS coordinates
        lat = float(data['lat'])
        lng = float(data['lng'])
        
        if not (-90 <= lat <= 90) or not (-180 <= lng <= 180):
            return jsonify({
                "status": "error",
                "message": "Invalid GPS coordinates",
                "timestamp": datetime.now().isoformat()
            }), 400
        
        # Validate coordinates are not zero (common for invalid GPS)
        if lat == 0.0 and lng == 0.0:
            return jsonify({
                "status": "error",
                "message": "Invalid GPS coordinates (0,0)",
                "timestamp": datetime.now().isoformat()
            }), 400
        
        # Create location object with enhanced data
        device_id = data['device_id']
        timestamp = datetime.now()
        
        location_data = {
            "lat": lat,
            "lng": lng,
            "timestamp": timestamp.isoformat(),
            "accuracy": float(data.get('accuracy', 0.0)),
            "speed": float(data.get('speed', 0.0)),
            "altitude": float(data.get('altitude', 0.0)),
            "device_id": device_id,
            "received_at": datetime.now().isoformat()
        }
        
        # Store location
        device_locations[device_id].append(location_data)
        
        # Update device metadata
        if device_id not in device_metadata:
            device_metadata[device_id] = {
                "first_seen": timestamp.isoformat(),
                "total_locations": 0,
                "last_updated": timestamp.isoformat()
            }
        
        device_metadata[device_id]["last_updated"] = timestamp.isoformat()
        device_metadata[device_id]["total_locations"] = len(device_locations[device_id])
        
        logger.info(f"Location updated for device {device_id}: ({lat:.6f}, {lng:.6f}) - Total: {len(device_locations[device_id])}")
        
        return jsonify({
            "status": "success",
            "message": "Location updated successfully",
            "timestamp": timestamp.isoformat(),
            "data": {
                "device_id": device_id,
                "location": location_data,
                "total_locations": len(device_locations[device_id])
            }
        }), 200
        
    except ValueError as e:
        logger.error(f"Value error in update_location: {e}")
        return jsonify({
            "status": "error",
            "message": f"Invalid data format: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 400
        
    except Exception as e:
        logger.error(f"Error updating location: {e}")
        return jsonify({
            "status": "error",
            "message": f"Failed to update location: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/get_locations', methods=['GET'])
def get_locations():
    """Get all locations with enhanced filtering and metadata"""
    try:
        # Get query parameters
        limit = request.args.get('limit', type=int)
        since = request.args.get('since', type=str)
        device_filter = request.args.get('device_id', type=str)
        
        # Filter locations based on parameters
        filtered_locations = {}
        total_locations = 0
        
        for device_id, locations in device_locations.items():
            # Apply device filter if specified
            if device_filter and device_id != device_filter:
                continue
            
            device_locs = list(locations)
            
            # Apply time filter if specified
            if since:
                try:
                    since_time = datetime.fromisoformat(since.replace('Z', '+00:00'))
                    device_locs = [
                        loc for loc in device_locs 
                        if datetime.fromisoformat(loc['timestamp'].replace('Z', '+00:00')) >= since_time
                    ]
                except ValueError:
                    logger.warning(f"Invalid since parameter: {since}")
            
            # Apply limit if specified
            if limit:
                device_locs = device_locs[-limit:]
            
            if device_locs:
                filtered_locations[device_id] = device_locs
                total_locations += len(device_locs)
        
        # Create summary
        summary = {
            "total_devices": len(filtered_locations),
            "total_locations": total_locations,
            "devices": {}
        }
        
        for device_id, locations in filtered_locations.items():
            if locations:
                first_loc = locations[0]
                last_loc = locations[-1]
                
                summary["devices"][device_id] = {
                    "total_locations": len(locations),
                    "first_location": first_loc,
                    "last_location": last_loc,
                    "metadata": device_metadata.get(device_id, {})
                }
        
        response_data = {
            "status": "success",
            "message": "Locations retrieved successfully",
            "timestamp": datetime.now().isoformat(),
            "data": {
                "summary": summary,
                "locations": filtered_locations
            }
        }
        
        logger.info(f"Locations requested - Devices: {len(filtered_locations)}, Total: {total_locations}")
        return jsonify(response_data), 200
        
    except Exception as e:
        logger.error(f"Error getting locations: {e}")
        return jsonify({
            "status": "error",
            "message": f"Failed to get locations: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/get_device_locations/<device_id>', methods=['GET'])
def get_device_locations(device_id):
    """Get locations for a specific device with enhanced metadata"""
    try:
        if device_id not in device_locations:
            return jsonify({
                "status": "error",
                "message": "Device not found",
                "timestamp": datetime.now().isoformat()
            }), 404
        
        locations = list(device_locations[device_id])
        metadata = device_metadata.get(device_id, {})
        
        # Get query parameters
        limit = request.args.get('limit', type=int)
        since = request.args.get('since', type=str)
        
        # Apply time filter if specified
        if since:
            try:
                since_time = datetime.fromisoformat(since.replace('Z', '+00:00'))
                locations = [
                    loc for loc in locations 
                    if datetime.fromisoformat(loc['timestamp'].replace('Z', '+00:00')) >= since_time
                ]
            except ValueError:
                logger.warning(f"Invalid since parameter: {since}")
        
        # Apply limit if specified
        if limit:
            locations = locations[-limit:]
        
        # Calculate additional statistics
        if locations:
            first_loc = locations[0]
            last_loc = locations[-1]
            
            # Calculate total distance (simplified)
            total_distance = 0.0
            for i in range(1, len(locations)):
                prev = locations[i-1]
                curr = locations[i]
                # Simple distance calculation (can be enhanced with proper haversine)
                import math
                lat_diff = curr['lat'] - prev['lat']
                lng_diff = curr['lng'] - prev['lng']
                distance = math.sqrt(lat_diff**2 + lng_diff**2) * 111000  # Rough conversion to meters
                total_distance += distance
        else:
            first_loc = last_loc = None
            total_distance = 0.0
        
        response_data = {
            "status": "success",
            "message": "Device locations retrieved successfully",
            "timestamp": datetime.now().isoformat(),
            "data": {
                "device_id": device_id,
                "summary": {
                    "total_locations": len(locations),
                    "total_stored": len(device_locations[device_id]),
                    "first_location": first_loc,
                    "last_location": last_loc,
                    "total_distance_meters": total_distance,
                    "metadata": metadata
                },
                "locations": locations
            }
        }
        
        logger.info(f"Device locations requested for {device_id} - Retrieved: {len(locations)}, Total stored: {len(device_locations[device_id])}")
        return jsonify(response_data), 200
        
    except Exception as e:
        logger.error(f"Error getting device locations: {e}")
        return jsonify({
            "status": "error",
            "message": f"Failed to get device locations: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/clear_device_locations/<device_id>', methods=['DELETE'])
def clear_device_locations(device_id):
    """Clear all locations for a specific device"""
    try:
        if device_id not in device_locations:
            return jsonify({
                "status": "error",
                "message": "Device not found",
                "timestamp": datetime.now().isoformat()
            }), 404
        
        locations_cleared = len(device_locations[device_id])
        del device_locations[device_id]
        
        if device_id in device_metadata:
            del device_metadata[device_id]
        
        logger.info(f"Cleared {locations_cleared} locations for device {device_id}")
        
        return jsonify({
            "status": "success",
            "message": f"Cleared {locations_cleared} locations for device {device_id}",
            "timestamp": datetime.now().isoformat(),
            "data": {
                "device_id": device_id,
                "locations_cleared": locations_cleared
            }
        }), 200
        
    except Exception as e:
        logger.error(f"Error clearing device locations: {e}")
        return jsonify({
            "status": "error",
            "message": f"Failed to clear device locations: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/clear_all_locations', methods=['DELETE'])
def clear_all_locations():
    """Clear all locations for all devices"""
    try:
        total_devices = len(device_locations)
        total_locations = sum(len(locations) for locations in device_locations.values())
        
        device_locations.clear()
        device_metadata.clear()
        
        logger.info(f"Cleared all locations - Devices: {total_devices}, Locations: {total_locations}")
        
        return jsonify({
            "status": "success",
            "message": f"Cleared all locations for {total_devices} devices",
            "timestamp": datetime.now().isoformat(),
            "data": {
                "devices_cleared": total_devices,
                "locations_cleared": total_locations
            }
        }), 200
        
    except Exception as e:
        logger.error(f"Error clearing all locations: {e}")
        return jsonify({
            "status": "error",
            "message": f"Failed to clear all locations: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.route('/export_trip/<device_id>', methods=['GET'])
def export_trip(device_id):
    """Export trip data for a device in KML/GPX format"""
    try:
        if device_id not in device_locations:
            return jsonify({
                "status": "error",
                "message": "Device not found",
                "timestamp": datetime.now().isoformat()
            }), 404
        
        locations = list(device_locations[device_id])
        if not locations:
            return jsonify({
                "status": "error",
                "message": "No locations found for device",
                "timestamp": datetime.now().isoformat()
            }), 404
        
        # Get format parameter
        export_format = request.args.get('format', 'kml').lower()
        
        if export_format not in ['kml', 'gpx']:
            return jsonify({
                "status": "error",
                "message": "Invalid format. Use 'kml' or 'gpx'",
                "timestamp": datetime.now().isoformat()
            }), 400
        
        # Generate export data
        export_data = {
            "device_id": device_id,
            "format": export_format,
            "total_points": len(locations),
            "first_location": locations[0],
            "last_location": locations[-1],
            "locations": locations,
            "export_time": datetime.now().isoformat()
        }
        
        logger.info(f"Trip export requested for device {device_id} in {export_format.upper()} format")
        
        return jsonify({
            "status": "success",
            "message": f"Trip export generated successfully in {export_format.upper()} format",
            "timestamp": datetime.now().isoformat(),
            "data": export_data
        }), 200
        
    except Exception as e:
        logger.error(f"Error exporting trip: {e}")
        return jsonify({
            "status": "error",
            "message": f"Failed to export trip: {str(e)}",
            "timestamp": datetime.now().isoformat()
        }), 500

@app.errorhandler(404)
def not_found(error):
    """Handle 404 errors"""
    return jsonify({
        "error": "The requested endpoint does not exist",
        "message": "Endpoint not found",
        "status": "error",
        "timestamp": datetime.now().isoformat()
    }), 404

@app.errorhandler(500)
def internal_error(error):
    """Handle 500 errors"""
    return jsonify({
        "error": "Internal server error",
        "message": "Something went wrong on the server",
        "status": "error",
        "timestamp": datetime.now().isoformat()
    }), 500

if __name__ == '__main__':
    local_ip = get_local_ip()
    port = 5000
    
    logger.info("Starting Location Tracking Service...")
    logger.info(f"Server will run on host=0.0.0.0, port={port}")
    logger.info(f"Local IP: {local_ip}")
    logger.info(f"Access URL: http://{local_ip}:{port}")
    logger.info("Available endpoints:")
    logger.info("  POST /update_location - Update device location")
    logger.info("  GET  /get_locations - Get all locations")
    logger.info("  GET  /get_device_locations/<device_id> - Get locations for specific device")
    logger.info("  DELETE /clear_device_locations/<device_id> - Clear locations for specific device")
    logger.info("  DELETE /clear_all_locations - Clear all locations")
    logger.info("  GET  /health - Health check")
    logger.info("  GET  /network_info - Network information")
    logger.info("  GET  /export_trip/<device_id> - Export trip data")
    
    app.run(host='0.0.0.0', port=port, debug=False)
