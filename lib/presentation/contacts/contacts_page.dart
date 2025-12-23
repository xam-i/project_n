import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/local/sqlite_helper.dart';
import '../../domain/entities/contact_entity.dart';

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  List<ContactEntity> _contacts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  Future<void> _fetchContacts({bool showLoader = true}) async {
    if (showLoader) setState(() => _isLoading = true);
    final data = await SQLiteHelper().getContacts();
    if (mounted) {
      setState(() {
        _contacts = data.map((e) => ContactEntity.fromMap(e)).toList();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _contacts.isEmpty) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: () => _fetchContacts(showLoader: false),
      child: _contacts.isEmpty
          ? const Center(
              child: SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: Text("No contacts saved"),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _contacts.length,
              cacheExtent: 1000,
              itemBuilder: (context, index) {
                final contact = _contacts[index];
                return _ContactCard(
                  key: ValueKey('contact_${contact.id ?? contact.phone}'),
                  contact: contact
                );
              },
            ),
    );
  }
}

class _ContactCard extends StatefulWidget {
  final ContactEntity contact;
  const _ContactCard({required super.key, required this.contact});

  @override
  State<_ContactCard> createState() => _ContactCardState();
}

class _ContactCardState extends State<_ContactCard> {
  bool _isExpanded = false;

  void _callNumber(String number) async {
    final Uri url = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  void _sendMessage(String number) async {
    final Uri url = Uri(scheme: 'sms', path: number);
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contact = widget.contact;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => setState(() => _isExpanded = !_isExpanded),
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
                    child: Text(contact.name[0].toUpperCase(), style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      contact.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                            _DataField(label: "Name", value: contact.name, icon: Icons.person),
                            _DataField(label: "Phone", value: contact.phone, icon: Icons.phone),
                            if (contact.email.isNotEmpty) 
                              _DataField(label: "Email", value: contact.email, icon: Icons.email),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _ActionButton(icon: Icons.call, label: "Call", color: Colors.green, onTap: () => _callNumber(contact.phone)),
                                _ActionButton(icon: Icons.message, label: "SMS", color: Colors.blue, onTap: () => _sendMessage(contact.phone)),
                              ],
                            ),
                          ],
                        )
                      : Padding(
                          padding: const EdgeInsets.only(left: 56, top: 8),
                          child: Text(
                            contact.phone,
                            style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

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

class _DataField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _DataField({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Text("$label: ", style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500), textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}
