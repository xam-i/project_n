import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../data/repositories/call_log_repository.dart';
import '../../domain/entities/call_log_entity.dart';
import '../../data/local/sqlite_helper.dart';
import '../../domain/entities/contact_entity.dart';

class LogsPageContent extends StatefulWidget {
  const LogsPageContent({super.key});

  @override
  State<LogsPageContent> createState() => _LogsPageContentState();
}

class _LogsPageContentState extends State<LogsPageContent> {
  final CallLogRepository _repository = CallLogRepositoryImpl();
  List<CallLogEntity> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _requestPermissionsAndFetchLogs();
  }

  Future<void> _requestPermissionsAndFetchLogs() async {
    final status = await [Permission.phone, Permission.contacts].request();
    if (status[Permission.phone]?.isGranted ?? false) {
      _fetchLogs();
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchLogs() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final logs = await _repository.getCallLogs();
      if (mounted) {
        setState(() {
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_logs.isEmpty) return const Center(child: Text("No logs available"));

    return RefreshIndicator(
      onRefresh: _fetchLogs,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _logs.length,
        cacheExtent: 1000,
        itemBuilder: (context, index) {
          final log = _logs[index];
          return _CallLogCard(
            key: ValueKey(
              'log_${log.timestamp.millisecondsSinceEpoch}_${log.number}',
            ),
            log: log,
          );
        },
      ),
    );
  }
}

class _CallLogCard extends StatefulWidget {
  final CallLogEntity log;
  const _CallLogCard({required super.key, required this.log});

  @override
  State<_CallLogCard> createState() => _CallLogCardState();
}

class _CallLogCardState extends State<_CallLogCard> {
  bool _isExpanded = false;
  ContactEntity? _contact;
  bool _isChecked = false;

  void _onToggleExpand() async {
    if (!_isChecked) {
      final data = await SQLiteHelper().getContactByPhone(widget.log.number);
      if (mounted) {
        setState(() {
          if (data != null) {
            _contact = ContactEntity.fromMap(data);
          }
          _isChecked = true;
          _isExpanded = !_isExpanded;
        });
      }
    } else {
      setState(() => _isExpanded = !_isExpanded);
    }
  }

  void _callNumber(String number) async {
    final Uri url = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  void _sendMessage(String number) async {
    final Uri url = Uri(scheme: 'sms', path: number);
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  void _addContactDialog(String number) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController(text: number);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Contact"),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Name"),
                validator: (v) => v!.isEmpty ? "Name required" : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneController,
                readOnly: true,
                decoration: const InputDecoration(labelText: "Phone Number"),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: emailController,
                decoration: const InputDecoration(labelText: "Email ID"),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final contact = ContactEntity(
                  name: nameController.text,
                  email: emailController.text,
                  phone: phoneController.text,
                  createdAt: DateTime.now().toIso8601String(),
                );
                await SQLiteHelper().insertContact(contact.toMap());
                if (mounted) {
                  setState(() {
                    _contact = contact;
                    _isExpanded = true;
                  });
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            child: const Text("Save"),
          ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
          ),
        ],
      ),
    );
  }

  void _showDetails(CallLogEntity log) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Call Details",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            _DetailTile(label: "Phone", value: log.number),
            _DetailTile(label: "Type", value: log.callTypeString),
            _DetailTile(label: "Duration", value: "${log.duration}s"),
            _DetailTile(
              label: "Date",
              value: DateFormat('dd MMM yyyy').format(log.timestamp),
            ),
            _DetailTile(
              label: "Time",
              value: DateFormat('hh:mm a').format(log.timestamp),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final log = widget.log;
    final name =
        _contact?.name ?? (log.name.isNotEmpty ? log.name : log.number);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: _onToggleExpand,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      _getIcon(log.type),
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          log.number,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ClipRect(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: _isExpanded
                      ? Column(
                          children: [
                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 16),
                            if (_contact != null) ...[
                              _DataRow(label: "Name", value: _contact!.name),
                              _DataRow(label: "Phone", value: _contact!.phone),
                              _DataRow(label: "Email", value: _contact!.email),
                            ] else
                              _DataRow(label: "Phone", value: log.number),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _ActionButton(
                                  icon: Icons.call,
                                  label: "Call",
                                  color: Colors.green,
                                  onTap: () => _callNumber(log.number),
                                ),
                                _ActionButton(
                                  icon: Icons.message,
                                  label: "SMS",
                                  color: Colors.blue,
                                  onTap: () => _sendMessage(log.number),
                                ),
                                _ActionButton(
                                  icon: Icons.info,
                                  label: "Info",
                                  color: Colors.orange,
                                  onTap: () => _showDetails(log),
                                ),
                                if (_contact == null)
                                  _ActionButton(
                                    icon: Icons.person_add,
                                    label: "Add",
                                    color: Colors.purple,
                                    onTap: () => _addContactDialog(log.number),
                                  ),
                              ],
                            ),
                          ],
                        )
                      : const SizedBox(width: double.infinity, height: 0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIcon(int type) {
    if (type == 1) return Icons.call_received;
    if (type == 2) return Icons.call_made;
    return Icons.call_missed;
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon, color: color),
          style: IconButton.styleFrom(backgroundColor: color.withOpacity(0.1)),
        ),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }
}

class _DataRow extends StatelessWidget {
  final String label;
  final String value;
  const _DataRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          Text(
            value.isNotEmpty ? value : "-",
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final String label;
  final String value;
  const _DetailTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
