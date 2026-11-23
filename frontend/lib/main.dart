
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
            ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  final String token;
  final Map<String, dynamic> user;

  const DashboardPage({
    super.key,
    required this.token,
    required this.user,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int selectedIndex = 0;

  late final ApiService apiService;

  late Future<Map<String, dynamic>> summaryFuture;

  late Future<List<dynamic>> typeFuture;

  late Future<List<dynamic>> statusFuture;

  late Future<List<dynamic>> severityFuture;

  late Future<List<dynamic>> overTimeFuture;

  @override
  void initState() {
    super.initState();

    // Create API service using the login token
    apiService = ApiService()..token = widget.token;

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
                        menuItems[selectedIndex],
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
                    child: selectedIndex == 0
                        ? buildDashboard()
                        : Center(
                            child: Text(
                              '${menuItems[selectedIndex]} page coming soon',
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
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


}