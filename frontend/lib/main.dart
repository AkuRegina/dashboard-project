import 'package:file_picker/file_picker.dart'; 
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'login_page.dart';
import 'api_service.dart';

void main() {
  runApp(const DeviationApp());
}

class DeviationApp extends StatefulWidget {
  const DeviationApp({super.key});

  @override
  State<DeviationApp> createState() => _DeviationAppState();
}

class _DeviationAppState extends State<DeviationApp> {
  String? authToken;
  Map<String, dynamic>? currentUser;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Deviation Dashboard',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF16805A),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
      ),
      home: authToken == null
          ? LoginPage(
              onLoginSuccess: (token, user) {
                setState(() {
                  authToken = token;
                  currentUser = user;
                });
              },
            )
          : DashboardPage(
              token: authToken!,
              user: currentUser!,
              onLogout: () {
                setState(() {
                  authToken = null;
                  currentUser = null;
                });
              }
            ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  final String token;
  final Map<String, dynamic> user;
  final VoidCallback onLogout;

  const DashboardPage({
    super.key,
    required this.token,
    required this.user,
    required this.onLogout,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int selectedIndex = 0;

  int? selectedDeviationId;

  int? selectedWorkerId;
  String? selectedWorkerName; 
  Future<Map<String, dynamic>>? workerDeviationsFuture;

  Future<Map<String, dynamic>>? deviationDetailsFuture;

  Future<List<dynamic>>? commentsFuture;

  Future<List<dynamic>>? deviationImagesFuture;

  bool isUploadingImage = false;

  final TextEditingController commentController =
    TextEditingController();

  bool isPostingComment = false;

  late final ApiService apiService;

  late Future<Map<String, dynamic>> summaryFuture;

  late Future<List<dynamic>> typeFuture;

  late Future<List<dynamic>> statusFuture;

  late Future<List<dynamic>> severityFuture;

  late Future<List<dynamic>> overTimeFuture;

  late Future<Map<String, dynamic>> deviationsFuture;

  late Future<int> overdueFuture;

  late Future<List<dynamic>> typeStatusFuture;

  late Future<List<dynamic>> assigneeFuture;

  late Future<Map<String, dynamic>> currentUserFuture;
  late Future<List<dynamic>> adminUsersFuture;


  @override
  void initState() {
    super.initState();

    // Create API service using the login token
    apiService = ApiService()..token = widget.token;

    // Request current user information
    currentUserFuture = apiService.getCurrentUser();

    // Request all users for Admin
    if (widget.user['role'] == 'admin') {
      adminUsersFuture = apiService.getAdminUsers();
    }

    // Request dashboard summary from Flask
    summaryFuture = apiService.getDashboardSummary();

    // Request deviations by type from Flask
    typeFuture = apiService.getDeviationsByType();

    // Request deviations by status from Flask
    statusFuture = apiService.getDeviationsByStatus();

    // Request deviations by severity from Flask
    severityFuture = apiService.getDeviationsBySeverity();

    // Request deviations over time from Flask
    overTimeFuture = apiService.getDeviationsOverTime();

    // Request deviations data from Flask
    deviationsFuture = apiService.getDeviations(
      page: 1,
      pageSize: 100,
    );

    // Request overdue count from Flask
    overdueFuture = apiService.getOverdueCount();

    // Request deviations by type and status from Flask
    typeStatusFuture =
        apiService.getDeviationsByTypeAndStatus();

    // Request deviations by assignee from Flask
    assigneeFuture =
      apiService.getDeviationsByAssignee();

  }

  final List<String> menuItems = [
    'Dashboard',
    'Deviations',
    'Analytics',
    'Settings',
  ];

  final List<IconData> menuIcons = [
    Icons.dashboard_outlined,
    Icons.assignment_outlined,
    Icons.analytics_outlined,
    Icons.settings_outlined,
  ];

  final TextEditingController deviationSearchController =
    TextEditingController();

  String? selectedDeviationStatus;
  String selectedOverdueFilter = 'all';

  void applyDeviationFilters() {
    setState(() {
      deviationsFuture = apiService.getDeviations(
        page: 1,
        pageSize: 100,
        search: deviationSearchController.text.trim(),
        status: selectedDeviationStatus,
        overdue: selectedOverdueFilter == 'all'
            ? null
            : selectedOverdueFilter == 'true',
      );
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // LEFT SIDEBAR
          Container(
            width: 230,
            color: const Color(0xFF14532D),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Deviation Tracker',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const Divider(color: Colors.white24),

                const SizedBox(height: 12),

                // NAVIGATION MENU
                ...List.generate(menuItems.length, (index) {
                  final isSelected = selectedIndex == index;

                  return InkWell(
                    onTap: () {
                      setState(() {
                        selectedIndex = index;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.16)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            menuIcons[index],
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child:Text(
                              menuItems[index],
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  );
                }),

                const Spacer(),

                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Deviation Tracker v1.0',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // MAIN CONTENT
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TOP HEADER
                Container(
                  height: 75,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Row(
                    children: [
                      Text(
                        selectedIndex == 4
                            ? 'User Management'
                            : menuItems[selectedIndex],
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.account_circle_outlined,
                        size: 30,
                        color: Color(0xFF14532D),
                      ),
                      const SizedBox(width: 10),
                      Text('${widget.user['f_name']} ${widget.user['l_name']}',),
                    ],
                  ),
                ),

                // PAGE CONTENT
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: switch (selectedIndex) {
                      0 => buildDashboard(),
                      1 => selectedDeviationId == null
                          ? buildDeviationsPage()
                          : buildDeviationDetails(),
                      2 => buildAnalyticsPage(),
                      3 => buildSettingsPage(),
                      4 => buildUserManagementPage(),
                      _ => const Center(child: Text('Page not found')),
                    },
                     
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // DASHBOARD CONTENT
  Widget buildDashboard() {
    return FutureBuilder<Map<String, dynamic>>(
      future: summaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF16805A),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 40,
                ),
                const SizedBox(height: 12),
                const Text('Failed to load dashboard data'),
                const SizedBox(height: 8),
                Text(
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      summaryFuture = apiService.getDashboardSummary();
                    });
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final data = snapshot.data!;

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Overview',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Monitor and manage project deviations.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 25),

              // KPI CARDS
              Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  buildKpiCard(
                    'Total Deviations',
                    '${data['total_deviations']}',
                    Icons.assignment_outlined,
                    const Color(0xFF16805A),
                  ),
                  buildKpiCard(
                    'Open',
                    '${data['open']}',
                    Icons.pending_actions,
                    Colors.orange,
                  ),
                  buildKpiCard(
                    'In Progress',
                    '${data['in_progress']}',
                    Icons.sync,
                    Colors.blue,
                  ),
                  buildKpiCard(
                    'Closed',
                    '${data['closed']}',
                    Icons.check_circle_outline,
                    Colors.green,
                  ),
                  buildKpiCard(
                    'Overdue',
                    '${data['overdue']}',
                    Icons.warning_amber_outlined,
                    Colors.red,
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // ANALYTICS CHARTS
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 900) {
                    // Narrow window: stack charts vertically
                    return Column(
                      children: [
                        buildChartCard(
                          'Deviations by Type',
                          buildTypeChart(),
                        ),
                        const SizedBox(height: 20),
                        buildChartCard(
                          'Deviations by Status',
                          buildStatusChart(),
                        ),
                      ],
                    );
                  }

                  // Wide window: display charts side by side
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: buildChartCard(
                          'Deviations by Type',
                          buildTypeChart(),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: buildChartCard(
                          'Deviations by Status',
                          buildStatusChart(),
                        ),
                      ),
                    ],
                  );
                },
              ),

              // NEW severity chart
              const SizedBox(height: 20),

              buildChartCard(
                'Deviations by Severity',
                buildSeverityChart(),
              ),

              const SizedBox(height: 20),

              buildChartCard(
                'Deviations over Time',
                buildOverTimeChart(),
              ),
            ],
          ),
        );
      },
    );
  }
  
  // DEVIATIONS PAGE
  Widget buildDeviationsPage() {
    return FutureBuilder<Map<String, dynamic>>(
      future: deviationsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF16805A),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Failed to load deviations: ${snapshot.error}'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: applyDeviationFilters,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final response = snapshot.data!;
        final items = response['items'] as List<dynamic>;
        final total = response['total'] ?? 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'All Deviations ($total)',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            // SEARCH FIELD
            TextField(
              controller: deviationSearchController,
              decoration: InputDecoration(
                hintText: 'Search by ID, description or ship...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    deviationSearchController.clear();
                    applyDeviationFilters();
                  },
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => applyDeviationFilters(),
            ),

            const SizedBox(height: 12),

            // FILTERS
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: selectedDeviationStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: null,
                        child: Text('All statuses'),
                      ),
                      DropdownMenuItem(
                        value: 'Open',
                        child: Text('Open'),
                      ),
                      DropdownMenuItem(
                        value: 'In Progress',
                        child: Text('In Progress'),
                      ),
                      DropdownMenuItem(
                        value: 'Closed',
                        child: Text('Closed'),
                      ),
                    ],
                    onChanged: (value) {
                      selectedDeviationStatus = value;
                      applyDeviationFilters();
                    },
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedOverdueFilter,
                    decoration: const InputDecoration(
                      labelText: 'Overdue',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('All'),
                      ),
                      DropdownMenuItem(
                        value: 'true',
                        child: Text('Overdue only'),
                      ),
                      DropdownMenuItem(
                        value: 'false',
                        child: Text('Not overdue'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        selectedOverdueFilter = value;
                        applyDeviationFilters();
                      }
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // DEVIATION LIST
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text('No deviations found.'),
                    )
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item =
                            items[index] as Map<String, dynamic>;

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            onTap: () {
                              final id = item['deviation_id'] as int;

                              setState(() {
                                selectedDeviationId = id;
                                deviationDetailsFuture = apiService.getDeviationDetails(id);
                                commentsFuture = apiService.getDeviationComments(id);
                                deviationImagesFuture = apiService.getDeviationImages(id);
                              });
                            },
                            title: Text(
                              'Deviation #${item['deviation_id']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${item['ship']} • '
                                '${item['concern_type']}\n'
                                'Severity: ${item['severity']}\n'
                                'Status: ${item['status']}\n'
                                'Deadline: ${item['deadline'] ?? 'Not set'}',
                              ),
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  // DEVIATION DETAILS PAGE
  Widget buildDeviationDetails() {
    return FutureBuilder<Map<String, dynamic>>(
      future: deviationDetailsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load deviation details: ${snapshot.error}',
            ),
          );
        }

        final data = snapshot.data!;

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // BACK BUTTON
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    selectedDeviationId = null;
                    deviationDetailsFuture = null;
                    commentsFuture = null;
                    deviationImagesFuture = null;
                  });
                },
                icon: const Icon(Icons.arrow_back),
                label: Text(
                  selectedWorkerId != null
                      ? 'Back to Worker Dashboard'
                      : 'Back to Deviations',
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'Deviation #${data['deviation_id']}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      buildDetailRow('Ship', data['ship']),
                      buildDetailRow('Concern Type', data['concern_type']),
                      buildDetailRow('Severity', data['severity']),
                      buildDetailRow('Status', data['status']),
                      buildDetailRow('Description', data['description']),
                      buildDetailRow('Submitted By', data['submitted_by_name']),
                      buildDetailRow('Assigned To', data['assigned_to_name']),
                      buildDetailRow('Deadline', data['deadline']),
                    ],
                  ),
                ),
              ),
              
              // Attachments section
              const SizedBox(height: 16),
              buildDeviationImagesSection(),
              const SizedBox(height: 16),

              // COMMENTS SECTION
              const SizedBox(height: 25),

              const Text(
                'Comments',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              FutureBuilder<List<dynamic>>(
                future: commentsFuture,
                builder: (context, commentSnapshot) {
                  if (commentSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (commentSnapshot.hasError) {
                    return Text(
                      'Failed to load comments: ${commentSnapshot.error}',
                    );
                  }

                  final comments = commentSnapshot.data ?? [];

                  if (comments.isEmpty) {
                    return const Text('No comments yet.');
                  }

                  return Column(
                    children: comments.map((comment) {
                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            comment['user_name'] ?? 'Unknown user',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              Text(comment['comment_text'] ?? ''),
                              const SizedBox(height: 6),
                              Text(
                                comment['created_at'] ?? '',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              // ADD A NEW COMMENT
              const SizedBox(height: 20),

              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Write a comment...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),

              const SizedBox(height: 12),

              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: isPostingComment ? null : submitComment,
                  icon: isPostingComment
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  label: const Text('Post Comment'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16805A),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),

            ],
          ),
        );
      },
    );
  }

  // SUBMIT COMMENT
  Future<void> submitComment() async {
    final text = commentController.text.trim();

    if (text.isEmpty || selectedDeviationId == null) {
      return;
    }

    setState(() {
      isPostingComment = true;
    });

    try {
      await apiService.addDeviationComment(
        deviationId: selectedDeviationId!,
        commentText: text,
      );

      if (!mounted) return;

      commentController.clear();

      setState(() {
        commentsFuture = apiService.getDeviationComments(
          selectedDeviationId!,
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment posted successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to post comment: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isPostingComment = false;
        });
      }
    }
  }

  // the image upload function
  Future<void> pickAndUploadImage() async {
    if (selectedDeviationId == null || isUploadingImage) return;

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );

      if (files.isEmpty) return;

      final file = files.first;

      setState(() {
        isUploadingImage = true;
      });

      final deviationId = selectedDeviationId!;

      await apiService.uploadDeviationImage(
        deviationId: deviationId,
        file: file,
      );

      if (!mounted) return;

      setState(() {
        deviationImagesFuture = apiService.getDeviationImages(deviationId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image uploaded successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to upload image: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploadingImage = false;
        });
      }
    }
  }

  // the image attachments section
  Widget buildDeviationImagesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Attachments',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: isUploadingImage ? null : pickAndUploadImage,
                  icon: isUploadingImage
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.add_photo_alternate),
                  label: Text(
                    isUploadingImage ? 'Uploading...' : 'Add Image',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<dynamic>>(
              future: deviationImagesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Text('Failed to load images: ${snapshot.error}');
                }

                final images = snapshot.data ?? [];

                if (images.isEmpty) {
                  return const Text('No images attached yet.');
                }

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: images.map<Widget>((image) {
                    final imageId = image['image_id'];

                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        '${ApiService.baseUrl}/api/images/$imageId',
                        width: 140,
                        height: 110,
                        fit: BoxFit.cover,
                        headers: {
                          'Authorization': 'Bearer ${widget.token}',
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 140,
                            height: 110,
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image),
                          );
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // DETAIL ROW
  Widget buildDetailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 5),
          Text(value?.toString() ?? 'Not available'),
        ],
      ),
    );
  }

  // ANALYTICS PAGE
  Widget buildAnalyticsPage() {
    // Show deviation details first
    if (selectedDeviationId != null) {
      return buildDeviationDetails();
    }

    // Otherwise show the selected worker dashboard
    if (selectedWorkerId != null) {
      return buildWorkerDashboard();
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analytics Overview',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Analyze deviation trends and team performance.',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 25),

          // OVERDUE ANALYSIS
          buildOverdueCard(),

          const SizedBox(height: 25),

          // DEVIATIONS BY TYPE AND STATUS
          buildTypeStatusCard(),

          const SizedBox(height: 25),

          // DEVIATIONS BY ASSIGNEE
          buildAssigneeCard(),
        ],
      ),
    );
  }

  // WORKER DASHBOARD
  Widget buildWorkerDashboard() {
    return FutureBuilder<Map<String, dynamic>>(
      future: workerDeviationsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading worker tasks: ${snapshot.error}'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: Text('No data available.'));
        }

        final response = snapshot.data!;
        final items = response['items'] as List<dynamic>;
        final total = response['total'] as int? ?? items.length;

        final open = items.where((item) =>
            item['status'] == 'Open').length;

        final inProgress = items.where((item) =>
            item['status'] == 'In Progress').length;

        final closed = items.where((item) =>
            item['status'] == 'Closed').length;

        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);

        final overdue = items.where((item) {
          if (item['status'] == 'Closed' || item['deadline'] == null) {
            return false;
          }

          final deadline = DateTime.tryParse(
            item['deadline'].toString(),
          );

          if (deadline == null) return false;

          final deadlineDate = DateTime(
            deadline.year,
            deadline.month,
            deadline.day,
          );

          return deadlineDate.isBefore(todayDate);
        }).length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    selectedWorkerId = null;
                    selectedWorkerName = null;
                    workerDeviationsFuture = null;
                  });
                },
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back to Analytics'),
              ),

              const SizedBox(height: 16),

              Text(
                '${selectedWorkerName ?? 'Worker'} Dashboard',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _workerKpiCard('Total Assigned', total, Icons.assignment),
                  _workerKpiCard('Open', open, Icons.pending_actions),
                  _workerKpiCard('In Progress', inProgress, Icons.sync),
                  _workerKpiCard('Closed', closed, Icons.check_circle),
                  _workerKpiCard('Overdue', overdue, Icons.warning),
                ],
              ),

              const SizedBox(height: 24),

              const Text(
                'Assigned Deviations',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              if (items.isEmpty)
                const Text('This worker has no assigned deviations.')
              else
                ...items.map((item) {
                  return Card(
                    child: ListTile(
                      onTap: () {
                        final id = item['deviation_id'] as int;

                        setState(() {
                          selectedDeviationId = id;
                          deviationDetailsFuture =
                              apiService.getDeviationDetails(id);
                          commentsFuture =
                              apiService.getDeviationComments(id);
                          deviationImagesFuture =
                              apiService.getDeviationImages(id);
                      });
                    },

                      title: Text(
                        item['description']?.toString() ??
                            'No description',
                      ),
                      subtitle: Text(
                        'Status: ${item['status'] ?? 'Unknown'}\n'
                        'Deadline: ${item['deadline'] ?? 'Not set'}',
                      ),
                      isThreeLine: true,
                      trailing: Text(
                        '#${item['deviation_id']}',
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  // the KPI card helper for buildWorkerDashboard
  Widget _workerKpiCard(String title, int value, IconData icon) {
    return SizedBox(
      width: 170,
      height: 130,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 26, color: const Color(0xFF16805A)),
              const SizedBox(height: 8),
              Text(
                value.toString(),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }

  // OVERDUE ANALYSIS CARD
  Widget buildOverdueCard() {
    return FutureBuilder<int>(
      future: overdueFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Text('Failed to load overdue data: ${snapshot.error}');
        }

        final overdueCount = snapshot.data ?? 0;

        return Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 40,
                ),
                const SizedBox(width: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Overdue Deviations',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$overdueCount',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // DEVIATIONS BY TYPE AND STATUS CARD
  Widget buildTypeStatusCard() {
    return FutureBuilder<List<dynamic>>(
      future: typeStatusFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Text(
            'Failed to load type/status data: ${snapshot.error}',
          );
        }

        final items = snapshot.data ?? [];

        final Map<String, Map<String, int>> grouped = {};

        for (final item in items) {
          final type = item['type'] as String;
          final status = item['status'] as String;
          final count = item['count'] as int;

          grouped.putIfAbsent(type, () => {
            'Open': 0,
            'In Progress': 0,
            'Closed': 0,
          });

          grouped[type]![status] = count;
        }

        return Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Deviations by Type and Status',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),

                Wrap(
                  spacing:20,
                  children: [
                    _buildLegendItem('Open', Colors.orange),
                    _buildLegendItem('In Progress', Colors.blue),
                    _buildLegendItem('Closed', Colors.green),
                  ],
                ),

                const SizedBox(height: 20),

                if (grouped.isEmpty)
                  const Text('No analytics data available.')
                else
                  ...grouped.entries.map((entry) {
                    final values = entry.value;
                    final total = values.values.fold<int>(
                      0,
                      (sum, value) => sum + value,
                    );

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${entry.key} ($total)',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _statusSegment(
                                values['Open']!,
                                Colors.orange), const SizedBox(width: 3),
                              _statusSegment(
                                values['In Progress']!,
                                Colors.blue), const SizedBox(width: 3),
                              _statusSegment(
                                values['Closed']!,
                                Colors.green),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }


  // STATUS BAR Helper 
  Widget _statusSegment(int count, Color color) {
    if (count == 0) {
      return const SizedBox.shrink();
    }

    return Expanded(
      flex: count,
      child: Container(
        height: 18,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }

  // DEVIATIONS BY ASSIGNEE CARD
  Widget buildAssigneeCard() {
    return FutureBuilder<List<dynamic>>(
      future: assigneeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Text('Failed to load assignee data: ${snapshot.error}');
        }

        final items = snapshot.data ?? [];

        if (items.isEmpty) {
          return buildChartCard(
            'Deviations by Assigned User',
            const Center(child: Text('No analytics data available.')),
          );
        }

        final maxCount = items.fold<int>(
          0,
          (maximum, item) {
            final count = item['count'] as int;
            return count > maximum ? count : maximum;
          },
        );


        return buildChartCard(
          'Deviations by Assigned User',
          Column(
            children: items.map((item) {
              final name = item['assigned_to_name'] as String;
              final count = item['count'] as int;
              final userId = item['assigned_to'] as int?;


              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                          flex: 3,
                          child: InkWell(
                            onTap: userId == null
                                ? null
                                : () {
                                    setState(() {
                                      selectedWorkerId = userId;
                                      selectedWorkerName = name;
                                      workerDeviationsFuture = apiService.getDeviations(
                                        page: 1,
                                        pageSize: 100,
                                        assignedTo: userId,
                                      );
                                    });
                                  },
                            child: Text(
                              name,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: userId == null
                                    ? Colors.black
                                    : const Color(0xFF16805A),
                                fontWeight: FontWeight.w600,
                                decoration: userId == null
                                    ? TextDecoration.none
                                    : TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                    Expanded(
                      flex: 5,
                      child: LinearProgressIndicator(
                        value: maxCount == 0 ? 0 : count / maxCount,
                        minHeight: 12,
                        backgroundColor: Colors.grey.shade200,
                        color: const Color(0xFF16805A),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('$count'),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }


  // REUSABLE KPI CARD
  Widget buildKpiCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: 210,
      height: 125,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child:Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, color: color),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget buildChartCard(String title, Widget chart) {
    return Container(
      height: 350,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),
          Expanded(child: chart),
        ],
      ),
    );
  }


  Widget buildTypeChart() {
    return FutureBuilder<List<dynamic>>(
      future: typeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF16805A),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load chart: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final data = snapshot.data ?? [];

        if (data.isEmpty) {
          return const Center(
            child: Text('No deviation data available'),
          );
        }

        final values = data
            .map((item) => (item['count'] as num).toDouble())
            .toList();

        final maxValue = values.reduce(
          (a, b) => a > b ? a : b,
        );

        return BarChart(
          BarChartData(
            maxY: maxValue + 2,
            barGroups: List.generate(data.length, (index) {
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: values[index],
                    color: const Color(0xFF16805A),
                    width: 24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              );
            }),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();

                    if (index < 0 || index >= data.length) {
                      return const SizedBox();
                    }

                    final label = data[index]['type'].toString();

                    const shortLabels = {
                      'Installation Issue': 'Install.',
                      'Material Issue': 'Material',
                      'Safety Concern': 'Safety',
                    };

                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        shortLabels[label] ?? label,
                        style: const TextStyle(fontSize: 10),
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
          ),
        );
      },
    );
  }


  
  Widget buildStatusChart() {
    return FutureBuilder<List<dynamic>>(
      future: statusFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF16805A),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load chart: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final data = snapshot.data ?? [];

        if (data.isEmpty) {
          return const Center(
            child: Text('No status data available'),
          );
        }

        final sections = data.map((item) {
          final status = item['status'].toString();
          final count = (item['count'] as num).toDouble();

          Color color;

          switch (status) {
            case 'Open':
              color = Colors.orange;
              break;
            case 'In Progress':
              color = Colors.blue;
              break;
            case 'Closed':
              color = Colors.green;
              break;
            default:
              color = Colors.grey;
          }

          return PieChartSectionData(
            value: count,
            color: color,
            title: '$status\n${count.toInt()}',
            radius: 65,
            titleStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          );
        }).toList();

        return PieChart(
          PieChartData(
            sections: sections,
            centerSpaceRadius: 35,
            sectionsSpace: 3,
          ),
        );
      },
    );
  }


  Widget buildSeverityChart() {
    return FutureBuilder<List<dynamic>>(
      future: severityFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF16805A),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load chart: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final data = snapshot.data ?? [];

        if (data.isEmpty) {
          return const Center(
            child: Text('No severity data available'),
          );
        }

        final values = data
            .map((item) => (item['count'] as num).toDouble())
            .toList();

        final maxValue = values.reduce(
          (a, b) => a > b ? a : b,
        );

        return BarChart(
          BarChartData(
            maxY: maxValue + 2,
            barGroups: List.generate(data.length, (index) {
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: values[index],
                    color: const Color(0xFF16805A),
                    width: 30,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              );
            }),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();

                    if (index < 0 || index >= data.length) {
                      return const SizedBox();
                    }

                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        data[index]['severity'].toString(),
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
          ),
        );
      },
    );
  }


  Widget buildOverTimeChart() {
    return FutureBuilder<List<dynamic>>(
      future: overTimeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF16805A),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load chart: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final data = snapshot.data ?? [];

        if (data.isEmpty) {
          return const Center(
            child: Text('No time-series data available'),
          );
        }

        final spots = data.asMap().entries.map((entry) {
          final count = (entry.value['count'] as num).toDouble();

          return FlSpot(
            entry.key.toDouble(),
            count,
          );
        }).toList();

        final maxValue = spots
            .map((spot) => spot.y)
            .reduce((a, b) => a > b ? a : b);

        return LineChart(
          LineChartData(
            minY: 0,
            maxY: maxValue + 2,
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: const Color(0xFF16805A),
                barWidth: 3,
                dotData: const FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: const Color(0xFF16805A).withValues(alpha: 0.1),
                ),
              ),
            ],
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: data.length > 6
                      ? (data.length / 5).ceilToDouble()
                      : 1,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();

                    if (index < 0 || index >= data.length) {
                      return const SizedBox();
                    }

                    final date = data[index]['date'].toString();
                    final shortDate = date.length >= 10
                        ? date.substring(5, 10)
                        : date;

                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        shortDate,
                        style: const TextStyle(fontSize: 9),
                      ),
                    );
                  },
                ),
              ),
            ),
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: true),
          ),
        );
      },
    );
  }


  // Handle logout
  Future<void> handleLogout() async {
    try {
      await apiService.logout();

      if (!mounted) return;

      widget.onLogout();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }


  // Show Change Password dialog
  Future<void> showChangePasswordDialog() async {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    String? errorMessage;
    bool isSaving = false;

    final passwordChanged = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Change Password'),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: currentPasswordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Current Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: newPasswordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'New Password',
                        prefixIcon: Icon(Icons.lock),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: confirmPasswordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm New Password',
                        prefixIcon: Icon(Icons.lock_reset),
                      ),
                    ),

                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                  ],
                ),
              ),
            ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final currentPassword =
                              currentPasswordController.text;
                          final newPassword =
                              newPasswordController.text;
                          final confirmPassword =
                              confirmPasswordController.text;

                          if (currentPassword.isEmpty ||
                              newPassword.isEmpty ||
                              confirmPassword.isEmpty) {
                            setDialogState(() {
                              errorMessage =
                                  'Please fill in all fields.';
                            });
                            return;
                          }

                          if (newPassword.length < 8 ||
                              newPassword.length > 128) {
                            setDialogState(() {
                              errorMessage =
                                  'New password must be 8–128 characters.';
                            });
                            return;
                          }

                          if (newPassword != confirmPassword) {
                            setDialogState(() {
                              errorMessage =
                                  'New passwords do not match.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                            errorMessage = null;
                          });

                          try {
                            await apiService.changePassword(
                              currentPassword: currentPassword,
                              newPassword: newPassword,
                            );

                            // Check that the dialog is still mounted
                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext, TraversalRequestFocusCallback);

                            // Check that the Dashboard page is still mounted
                            if (!mounted) return;

                            widget.onLogout();
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                              errorMessage = e
                                  .toString()
                                  .replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();

    if (passwordChanged == true && mounted) {
      widget.onLogout();
    }
  }

  // Refresh Admin user list
  void refreshAdminUsers() {
    setState(() {
      adminUsersFuture = apiService.getAdminUsers();
    });
  }


  // Show Create User dialog
  Future<void> showCreateUserDialog() async {
    final firstNameController = TextEditingController();
    final lastNameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    String selectedRole = 'worker';
    String? errorMessage;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create New User'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: firstNameController,
                        decoration: const InputDecoration(
                          labelText: 'First Name',
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: lastNameController,
                        decoration: const InputDecoration(
                          labelText: 'Last Name',
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: confirmPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Confirm Password',
                        ),
                      ),
                      const SizedBox(height: 16),

                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'User Role',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'admin',
                            child: Text('Admin'),
                          ),
                          DropdownMenuItem(
                            value: 'manager',
                            child: Text('Manager'),
                          ),
                          DropdownMenuItem(
                            value: 'worker',
                            child: Text('Worker'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    selectedRole = value;
                                  });
                                }
                              },
                      ),

                      if (errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final firstName =
                              firstNameController.text.trim();
                          final lastName =
                              lastNameController.text.trim();
                          final email =
                              emailController.text.trim();
                          final password =
                              passwordController.text;
                          final confirmPassword =
                              confirmPasswordController.text;

                          if (firstName.isEmpty ||
                              lastName.isEmpty ||
                              email.isEmpty ||
                              password.isEmpty ||
                              confirmPassword.isEmpty) {
                            setDialogState(() {
                              errorMessage =
                                  'Please fill in all fields.';
                            });
                            return;
                          }

                          if (password.length < 8 ||
                              password.length > 128) {
                            setDialogState(() {
                              errorMessage =
                                  'Password must be 8–128 characters.';
                            });
                            return;
                          }

                          if (password != confirmPassword) {
                            setDialogState(() {
                              errorMessage =
                                  'Passwords do not match.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                            errorMessage = null;
                          });

                          try {
                            await apiService.createUser(
                              firstName: firstName,
                              lastName: lastName,
                              email: email,
                              password: password,
                              role: selectedRole,
                            );

                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext);

                            if (!mounted) return;

                            refreshAdminUsers();

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'User created successfully!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                              errorMessage = e.toString()
                                  .replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Create User'),
                ),
              ],
            );
          },
        );
      },
    );

    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
  }

  // Activate or deactivate a user
  Future<void> toggleUserStatus(
    Map<String, dynamic> user,
  ) async {
    final userId = user['user_id'] as int;
    final isActive = user['is_active'] == true;

    // Prevent changing your own account status
    if (userId == widget.user['user_id']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot deactivate your own account.'),
        ),
      );
      return;
    }

    final action = isActive ? 'deactivate' : 'activate';

    try {
      await apiService.updateUser(
        userId: userId,
        isActive: !isActive,
      );

      if (!mounted) return;

      refreshAdminUsers();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('User $action successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to $action user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Show Edit User dialog
  Future<void> showEditUserDialog(
    Map<String, dynamic> user,
  ) async {
    final firstNameController =
        TextEditingController(text: user['f_name'].toString());

    final lastNameController =
        TextEditingController(text: user['l_name'].toString());

    final emailController =
        TextEditingController(text: user['email'].toString());

    String selectedRole = user['role'].toString();
    String? errorMessage;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit User'),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: firstNameController,
                      decoration: const InputDecoration(
                        labelText: 'First Name',
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: lastNameController,
                      decoration: const InputDecoration(
                        labelText: 'Last Name',
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                      ),
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'User Role',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'admin',
                          child: Text('Admin'),
                        ),
                        DropdownMenuItem(
                          value: 'manager',
                          child: Text('Manager'),
                        ),
                        DropdownMenuItem(
                          value: 'worker',
                          child: Text('Worker'),
                        ),
                      ],
                      onChanged: isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setDialogState(() {
                                  selectedRole = value;
                                });
                              }
                            },
                    ),

                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final firstName =
                              firstNameController.text.trim();
                          final lastName =
                              lastNameController.text.trim();
                          final email =
                              emailController.text.trim();

                          if (firstName.isEmpty ||
                              lastName.isEmpty ||
                              email.isEmpty) {
                            setDialogState(() {
                              errorMessage =
                                  'Please fill in all fields.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                            errorMessage = null;
                          });

                          try {
                            await apiService.updateUser(
                              userId: user['user_id'] as int,
                              firstName: firstName,
                              lastName: lastName,
                              email: email,
                              role: selectedRole,
                            );

                            if (!dialogContext.mounted) return;

                            Navigator.pop(dialogContext);

                            if (!mounted) return;

                            refreshAdminUsers();

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'User updated successfully!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                              errorMessage = e.toString()
                                  .replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  child: isSaving
                      ? const CircularProgressIndicator()
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );

    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
  }

  // Show Reset Password dialog
  Future<void> showResetPasswordDialog(
    Map<String, dynamic> user,
  ) async {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();

    final userId = user['user_id'] as int;
    final userName = '${user['f_name']} ${user['l_name']}';

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Reset Password'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Set a new password for $userName.'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm New Password',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final password = passwordController.text;
                  final confirm = confirmController.text;

                  if (password.isEmpty || confirm.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please fill in both password fields.'),
                      ),
                    );
                    return;
                  }

                  if (password != confirm) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Passwords do not match.'),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Reset Password'),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      await apiService.resetUserPassword(
        userId: userId,
        newPassword: passwordController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset for $userName successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reset password: $e')),
      );
    } finally {
      passwordController.dispose();
      confirmController.dispose();
    }
  }


  // USER MANAGEMENT PAGE
  Widget buildUserManagementPage() {
    return FutureBuilder<List<dynamic>>(
      future: adminUsersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Failed to load users: ${snapshot.error}'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: refreshAdminUsers,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final users = snapshot.data ?? [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // PAGE HEADER
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      selectedIndex = 3;
                    });
                  },
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Back to Settings',
                ),

                const SizedBox(width: 8),

                const Expanded(
                  child: Text(
                    'Registered Users',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                IconButton(
                  onPressed: refreshAdminUsers,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh users',
                ),
              ],
            ),

            const SizedBox(height: 16),

            const SizedBox(height: 12),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: showCreateUserDialog,
                icon: const Icon(Icons.person_add),
                label: const Text('Create User'),
              ),
            ),

            const SizedBox(height: 16),

            // USER LIST
            Expanded(
              child: users.isEmpty
                  ? const Center(
                      child: Text('No registered users found.'),
                    )
                  : ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user =
                            users[index] as Map<String, dynamic>;

                        final isActive =
                            user['is_active'] == true;

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  const Color(0xFF16805A),
                              child: Text(
                                user['f_name']
                                    .toString()
                                    .substring(0, 1)
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ),

                            title: Text(
                              '${user['f_name']} ${user['l_name']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            subtitle: Text(
                              '${user['email']}\n'
                              'Role: ${user['role']}\n'
                              'Status: ${isActive ? 'Active' : 'Inactive'}',
                            ),

                            isThreeLine: true,

                            trailing: PopupMenuButton<String>(
                              tooltip: 'User actions',
                              onSelected: (value) {
                                if (value == 'edit') {
                                  showEditUserDialog(user);
                                } else if (value == 'toggle_status') {
                                  toggleUserStatus(user);
                                } else if (value== 'reset_password') {
                                  showResetPasswordDialog(user);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined),
                                      SizedBox(width: 10),
                                      Text('Edit User'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'toggle_status',
                                  child: Row(
                                    children: [
                                      Icon(
                                        isActive
                                            ? Icons.person_off_outlined
                                            : Icons.person_outline,
                                        color: isActive ? Colors.red : Colors.green,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        isActive
                                            ? 'Deactivate User'
                                            : 'Activate User',
                                      ),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'reset_password',
                                  child: Text('Reset Password'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  // SETTINGS PAGE
  Widget buildSettingsPage() {
    return FutureBuilder<Map<String, dynamic>>(
      future: currentUserFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load account information: ${snapshot.error}',
            ),
          );
        }

        final user = snapshot.data!;

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Manage your account and application settings.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 25),

              // ACCOUNT INFORMATION
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Account Information',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: const Text('Full Name'),
                        subtitle: Text(
                          '${user['f_name']} ${user['l_name']}',
                        ),
                      ),

                      ListTile(
                        leading: const Icon(Icons.email_outlined),
                        title: const Text('Email Address'),
                        subtitle: Text(user['email'].toString()),
                      ),

                      ListTile(
                        leading: const Icon(Icons.admin_panel_settings_outlined),
                        title: const Text('Role'),
                        subtitle: Text(
                          user['role'].toString().toUpperCase(),
                        ),
                      ),

                      ListTile(
                        leading: const Icon(Icons.verified_user_outlined),
                        title: const Text('Account Status'),
                        subtitle: Text(
                          user['is_active'] == true
                              ? 'Active'
                              : 'Inactive',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // SECURITY SECTION
              Card(
                color: Colors.white,
                child: ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Security'),
                  subtitle: const Text('Change your account password'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: showChangePasswordDialog,
                ),
              ),

              const SizedBox(height: 20),

              // USER MANAGEMENT SECTION
              if (widget.user['role'] == 'admin')
                Card(
                  color: Colors.white,
                  child: ListTile(
                    leading: const Icon(Icons.people_outline),
                    title: const Text('User Management'),
                    subtitle: const Text(
                      'Manage registered users and create accounts',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      setState(() {
                        selectedIndex = 4;
                      });
                    }
                  ),
                ),

              const SizedBox(height: 20),

              // LOGOUT BUTTON
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: handleLogout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }


  @override
  void dispose() {
    deviationSearchController.dispose();
    super.dispose();
  }
}