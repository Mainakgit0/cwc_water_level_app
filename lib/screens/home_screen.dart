import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../database/database_helper.dart';
import '../models/monitoring_site.dart';
import 'new_reading_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'enhanced_public_submission_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<MonitoringSite> _assignedSites = [];
  Map<String, int> _pendingSyncCounts = {};
  bool _isLoading = true;
  Position? _currentPosition;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
    _requestLocationPermission();
  }

  Future<void> _requestLocationPermission() async {
    final locationService = Provider.of<LocationService>(context, listen: false);
    await locationService.requestLocationPermission();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      final locationService = Provider.of<LocationService>(context, listen: false);
      Position? position = await locationService.getCurrentLocation();
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }
    } catch (e) {
      print('Error getting current location: $e');
    }
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final authService = Provider.of<AuthService>(context, listen: false);
      if (!authService.isLoggedIn || authService.currentUser == null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => LoginScreen()),
        );
        return;
      }

      final dbHelper = DatabaseHelper.instance;
      final userId = authService.currentUser!.userId;

      // Load assigned sites
      List<MonitoringSite> sites = await dbHelper.getSitesForUser(userId);
      
      // Load pending sync counts for each site
      Map<String, int> syncCounts = {};
      for (MonitoringSite site in sites) {
        int count = await dbHelper.getPendingSyncCountForSite(site.siteId);
        syncCounts[site.siteId] = count;
      }

      if (mounted) {
        setState(() {
          _assignedSites = sites;
          _pendingSyncCounts = syncCounts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load monitoring sites: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshData() async {
    await _loadData();
    await _getCurrentLocation();
  }

  void _navigateToNewReading(MonitoringSite site) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NewReadingScreen(site: site),
      ),
    ).then((_) => _refreshData()); // Refresh data when returning
  }

  Future<void> _logout() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.logout();
    
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }

  String _formatDistance(double distanceInMeters) {
    final locationService = Provider.of<LocationService>(context, listen: false);
    return locationService.formatDistance(distanceInMeters);
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userInfo = authService.getUserDisplayInfo();

    return Scaffold(
      appBar: AppBar(
        title: Text('Monitoring Sites'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _refreshData,
          ),
          PopupMenuButton<void>(
            icon: Icon(Icons.account_circle),
            itemBuilder: (context) => <PopupMenuEntry<void>>[
              PopupMenuItem(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      userInfo['name'] ?? 'User',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      userInfo['userId'] ?? '',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    Text(
                      userInfo['department'] ?? '',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
                enabled: false,
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                child: Row(
                  children: [
                    Icon(Icons.person, size: 20),
                    SizedBox(width: 8),
                    Text('Profile'),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ProfileScreen()),
                  );
                },
              ),
              PopupMenuItem(
                child: Row(
                  children: [
                    Icon(Icons.public, size: 20),
                    SizedBox(width: 8),
                    Text('Public Submission'),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => EnhancedPublicSubmissionScreen()),
                  );
                },
              ),
              PopupMenuItem(
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20),
                    SizedBox(width: 8),
                    Text('Logout'),
                  ],
                ),
                onTap: _logout,
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: _assignedSites.isNotEmpty ? () => _showSiteSelectionDialog() : null,
        child: Icon(Icons.add),
        tooltip: 'Start New Reading',
        backgroundColor: _assignedSites.isNotEmpty ? null : Colors.grey,
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading monitoring sites...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            SizedBox(height: 16),
            Text(
              'Error Loading Data',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _refreshData,
              child: Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_assignedSites.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'No Monitoring Sites Assigned',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Contact your supervisor to assign monitoring sites.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Status Summary Card
        Card(
          margin: EdgeInsets.all(16),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assigned Sites',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_assignedSites.length} sites',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getTotalPendingCount() > 0 
                        ? Colors.orange[100] 
                        : Colors.green[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_getTotalPendingCount()} Pending Sync',
                    style: TextStyle(
                      color: _getTotalPendingCount() > 0 
                          ? Colors.orange[800] 
                          : Colors.green[800],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // Sites List
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refreshData,
            child: ListView.builder(
              itemCount: _assignedSites.length,
              itemBuilder: (context, index) {
                final site = _assignedSites[index];
                final pendingCount = _pendingSyncCounts[site.siteId] ?? 0;
                
                return _buildSiteCard(site, pendingCount);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSiteCard(MonitoringSite site, int pendingCount) {
    double? distance;
    if (_currentPosition != null) {
      distance = site.distanceFromLocation(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );
    }

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color(0xFF1565C0),
          child: Icon(
            Icons.location_on,
            color: Colors.white,
          ),
        ),
        title: Text(
          site.siteName,
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${site.riverName} • ${site.district}, ${site.state}'),
            SizedBox(height: 4),
            Row(
              children: [
                if (distance != null) ...[
                  Icon(Icons.navigation, size: 16, color: Colors.grey[600]),
                  SizedBox(width: 4),
                  Text(
                    _formatDistance(distance),
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  SizedBox(width: 16),
                ],
                if (pendingCount > 0) ...[
                  Icon(Icons.sync_problem, size: 16, color: Colors.orange[600]),
                  SizedBox(width: 4),
                  Text(
                    '$pendingCount pending',
                    style: TextStyle(color: Colors.orange[600]),
                  ),
                ] else ...[
                  Icon(Icons.check_circle, size: 16, color: Colors.green[600]),
                  SizedBox(width: 4),
                  Text(
                    'Synced',
                    style: TextStyle(color: Colors.green[600]),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => _navigateToNewReading(site),
      ),
    );
  }

  void _showSiteSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Select Monitoring Site'),
        content: Container(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _assignedSites.length,
            itemBuilder: (context, index) {
              final site = _assignedSites[index];
              return ListTile(
                leading: Icon(Icons.location_on),
                title: Text(site.siteName),
                subtitle: Text('${site.riverName} • ${site.district}'),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToNewReading(site);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
        ],
      ),
    );
  }

  int _getTotalPendingCount() {
    return _pendingSyncCounts.values.fold(0, (sum, count) => sum + count);
  }
}