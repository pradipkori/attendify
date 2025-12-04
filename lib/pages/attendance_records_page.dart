import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class AttendanceRecordsPage extends StatefulWidget {
  const AttendanceRecordsPage({super.key});

  @override
  State<AttendanceRecordsPage> createState() => _AttendanceRecordsPageState();
}

class _AttendanceRecordsPageState extends State<AttendanceRecordsPage> {
  String? _selectedLectureId;
  DateTimeRange? _dateRange;
  String _search = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _fetchLectures() async {
    final snap = await FirebaseFirestore.instance
        .collection('lectures')
        .orderBy('date', descending: true)
        .get();
    return snap.docs;
  }

  Stream<List<Map<String, dynamic>>> _attendanceStream() {
    if (_selectedLectureId != null) {
      return FirebaseFirestore.instance
          .collection('lectures')
          .doc(_selectedLectureId)
          .collection('attendance')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snap) {
        return snap.docs.map((d) {
          final m = d.data();
          m['id'] = d.id;
          return m;
        }).toList();
      });
    }

    return FirebaseFirestore.instance
        .collection('attendance')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs.map((d) {
        final m = d.data();
        m['id'] = d.id;
        return m;
      }).toList();
    });
  }

  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> list) {
    return list.where((m) {
      if (_selectedLectureId != null &&
          m['lectureId'] != null &&
          m['lectureId'] != _selectedLectureId) {
        return false;
      }

      if (_dateRange != null && m['timestamp'] != null) {
        final ts = m['timestamp'];
        DateTime d;

        if (ts is Timestamp) {
          d = ts.toDate();
        } else if (ts is int) {
          d = DateTime.fromMillisecondsSinceEpoch(ts);
        } else {
          d = DateTime.tryParse(ts.toString()) ?? DateTime.now();
        }

        if (d.isBefore(_dateRange!.start) || d.isAfter(_dateRange!.end)) {
          return false;
        }
      }

      if (_search.isNotEmpty) {
        final name = (m['studentName'] ?? '').toString().toLowerCase();
        final roll = (m['studentRoll'] ?? '').toString().toLowerCase();
        return name.contains(_search) || roll.contains(_search);
      }

      return true;
    }).toList();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
      initialDateRange:
          _dateRange ?? DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
    );

    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  String _formatDate(dynamic ts) {
    if (ts == null) return '-';

    DateTime d;

    if (ts is Timestamp) {
      d = ts.toDate();
    } else if (ts is int) {
      d = DateTime.fromMillisecondsSinceEpoch(ts);
    } else {
      d = DateTime.tryParse(ts.toString()) ?? DateTime.now();
    }

    return DateFormat.yMMMd().add_jm().format(d);
  }

  Future<void> _exportToCsv(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No rows to export')));
      return;
    }

    List<List<String>> csv = [
      ['LectureId', 'StudentId', 'Name', 'Roll', 'Status', 'Timestamp']
    ];

    for (final r in rows) {
      csv.add([
        (r['lectureId'] ?? '').toString(),
        (r['studentId'] ?? r['id'] ?? '').toString(),
        (r['studentName'] ?? '').toString(),
        (r['studentRoll'] ?? '').toString(),
        (r['status'] ?? '').toString(),
        _formatDate(r['timestamp']),
      ]);
    }

    final csvString = csv.map((e) => e.join(',')).join('\n');

    await Clipboard.setData(ClipboardData(text: csvString));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CSV copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f5f5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6A00),
        title: const Text('Attendance Records'),
        actions: [
          IconButton(icon: const Icon(Icons.filter_alt), onPressed: _pickDateRange),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: () {
              setState(() {
                _selectedLectureId = null;
                _dateRange = null;
                _search = '';
                _searchCtrl.clear();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: FutureBuilder(
                    future: _fetchLectures(),
                    builder: (context, snap) {
                      final lectures = snap.data ?? [];

                      return DropdownButtonFormField<String?>(
                        initialValue: _selectedLectureId,
                        items: [
                          const DropdownMenuItem(value: null, child: Text('All Lectures')),
                          ...lectures.map((d) {
                            final title = (d['title'] ?? d.id).toString();
                            return DropdownMenuItem(value: d.id, child: Text(title));
                          }),
                        ],
                        onChanged: (v) => setState(() => _selectedLectureId = v),
                        decoration: const InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      hintText: 'Search name/roll',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  ),
                ),
              ],
            ),
          ),

          if (_dateRange != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'From ${DateFormat.yMMMd().format(_dateRange!.start)} '
                'to ${DateFormat.yMMMd().format(_dateRange!.end)}',
              ),
            ),

          Expanded(
            child: StreamBuilder(
              stream: _attendanceStream(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(child: Text('Error loading data'));
                }

                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final filtered = _applyFilters(snap.data!);

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        children: [
                          Text('Rows: ${filtered.length}'),
                          const Spacer(),
                          ElevatedButton.icon(
                            onPressed: () => _exportToCsv(filtered),
                            icon: const Icon(Icons.download),
                            label: const Text('CSV'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final r = filtered[i];

                          final status = (r['status']?.toString() ?? 'present').toLowerCase();
                          final isPresent = status == 'present';

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: ListTile(
                              title: Text(r['studentName'] ?? r['studentId'] ?? '-'),
                              subtitle: Text(
                                '${r['studentRoll'] ?? ''} • ${_formatDate(r['timestamp'])}',
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isPresent ? Colors.green.shade100 : Colors.red.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    color: isPresent ? Colors.green.shade800 : Colors.red.shade800,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
