import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import '../services/api_service.dart';

class DailyReadingChart extends StatefulWidget {
  final String bookId;
  final String userId;

  const DailyReadingChart({
    super.key,
    required this.bookId,
    required this.userId,
  });

  @override
  State<DailyReadingChart> createState() => _DailyReadingChartState();
}

class _DailyReadingChartState extends State<DailyReadingChart> {
  List<FlSpot> sessionSpots = [];
  bool isLoading = true;
  String? errorMessage;
  List<dynamic> bookActivities = [];
  late String selectedBookId;
  String? selectedDay;
  List<Map<String, dynamic>> selectedDaySessions = [];

  @override
  void initState() {
    super.initState();
    selectedBookId = widget.bookId;
    _fetchReadingProgress();
  }

  Future<void> _fetchReadingProgress() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
        sessionSpots = [];
        selectedDaySessions = [];
      });

      List<dynamic> activities = await ApiService.getUserActivity(widget.userId);
      bookActivities = activities;

      if (activities.isEmpty) {
        setState(() {
          sessionSpots = _generateSampleData();
          isLoading = false;
        });
        return;
      }

      if (selectedDay == null) {
        for (var book in activities) {
          if (book['bookId'] == selectedBookId && book['readingActivities'].isNotEmpty) {
            selectedDay = book['readingActivities'].first['date'];
            break;
          }
        }
      }

      List<Map<String, dynamic>> sessions = [];
      for (var book in activities) {
        if (book['bookId'] == selectedBookId) {
          for (var activity in book['readingActivities']) {
            if (activity['date'] == selectedDay) {
              for (var session in activity['readingSessions']) {
                final time = DateTime.parse(session['time']);
                final xValue = time.hour + (time.minute / 60.0);
                sessions.add({
                  'time': time,
                  'xValue': xValue,
                  'completedPages': session['completedPages'].toDouble(),
                });
              }
            }
          }
        }
      }

      sessions.sort((a, b) => a['xValue'].compareTo(b['xValue']));

      for (var session in sessions) {
        sessionSpots.add(FlSpot(session['xValue'], session['completedPages']));
      }

      setState(() {
        selectedDaySessions = sessions;
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching reading progress: $e');
      setState(() {
        sessionSpots = _generateSampleData();
        errorMessage = 'Failed to load reading data';
        isLoading = false;
      });
    }
  }

  List<FlSpot> _generateSampleData() {
    return [
      FlSpot(10.0, 5),
      FlSpot(10.25, 10),
      FlSpot(11.5, 8),
      FlSpot(14.75, 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (sessionSpots.isEmpty) {
      return Container(
        height: 200,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.auto_graph_outlined, size: 48, color: Colors.grey),
              const SizedBox(height: 8),
              const Text(
                'No reading data available for this day',
                style: TextStyle(color: Colors.grey),
              ),
              if (errorMessage != null)
                Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
            ],
          ),
        ),
      );
    }

    // Calculate minX and maxX based on data
    double minXData = sessionSpots.map((s) => s.x).reduce((a, b) => a < b ? a : b);
    double maxXData = sessionSpots.map((s) => s.x).reduce((a, b) => a > b ? a : b);
    double minX = minXData.floorToDouble();
    double maxX = maxXData.ceilToDouble();
    minX = math.max(0, minX);
    maxX = math.min(23, maxX);

    // Calculate minY and maxY
    double minY = 0;
    double maxDataY = sessionSpots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    double maxY = maxDataY * 1.2;

    // Calculate dynamic interval for y-axis
    double interval = math.max(1, (maxDataY / 5).ceil().toDouble());

    return Container(
      height: 400,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reading Sessions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: selectedDay,
            hint: const Text('Select a day'),
            isExpanded: true,
            items: _getAvailableDays().map((day) {
              final date = DateTime.parse(day);
              final formattedDate = DateFormat('dd/MM/yyyy').format(date);
              return DropdownMenuItem(
                value: day,
                child: Text(formattedDate),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedDay = value;
                _fetchReadingProgress();
              });
            },
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: interval,
                  verticalInterval: 2,
                  getDrawingHorizontalLine: (value) {
                    return const FlLine(
                      color: Color(0xFFE5E7EB),
                      strokeWidth: 1,
                    );
                  },
                  getDrawingVerticalLine: (value) {
                    return const FlLine(
                      color: Color(0xFFE5E7EB),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value >= minX && value <= maxX && value == value.roundToDouble()) {
                          return SideTitleWidget(
                            axisSide: meta.axisSide,
                            child: Text(
                              '${value.toInt()}',
                              style: const TextStyle(
                                color: Color(0xFF6B7280),
                                fontWeight: FontWeight.w500,
                                fontSize: 10,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: interval,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          child: Text(
                            '${value.toInt()}',
                            style: const TextStyle(
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w500,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                ),
                minX: minX,
                maxX: maxX,
                minY: minY,
                maxY: maxY,
                lineBarsData: [
                  LineChartBarData(
                    spots: sessionSpots,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2DD4BF), Color(0xFF99F6E4)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: const Color(0xFF2DD4BF),
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: const LinearGradient(
                        colors: [Color(0x332DD4BF), Color(0x1A2DD4BF)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    isCurved: true,
                    curveSmoothness: 0.35,
                    preventCurveOverShooting: true,
                  ),
                ],
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    tooltipBgColor: const Color(0xFF374151),
                    getTooltipItems: (List<LineBarSpot> touchedSpots) {
                      return touchedSpots.map((spot) {
                        int hour = spot.x.floor();
                        double fractional = spot.x - hour;
                        int minute = (fractional * 60).round();
                        String timeStr = '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
                        return LineTooltipItem(
                          '$timeStr - ${spot.y.toInt()} pages',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (selectedDaySessions.isNotEmpty)
            Text(
              'Sessions: ${selectedDaySessions.map((s) => "${DateFormat('HH:mm').format(s['time'])} - ${s['completedPages']} pages").join(", ")}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
        ],
      ),
    );
  }

  Set<String> _getAvailableDays() {
    Set<String> availableDays = {};
    for (var book in bookActivities) {
      if (book['bookId'] == selectedBookId) {
        for (var activity in book['readingActivities']) {
          if (activity['date'] != null) {
            availableDays.add(activity['date']);
          }
        }
      }
    }
    return availableDays;
  }
}
