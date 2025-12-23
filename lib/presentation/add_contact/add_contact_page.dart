import 'package:flutter/material.dart';
import '../../data/local/sqlite_helper.dart';
import '../../domain/entities/contact_entity.dart';

class AddContactPage extends StatefulWidget {
  const AddContactPage({super.key});

  @override
  State<AddContactPage> createState() => _AddContactPageState();
}

class _AddContactPageState extends State<AddContactPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  Future<void> _saveContact() async {
    if (_formKey.currentState!.validate()) {
      final contact = ContactEntity(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        createdAt: DateTime.now().toIso8601String(),
      );
      
      try {
        await SQLiteHelper().insertContact(contact.toMap());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Contact saved successfully")));
          _nameController.clear();
          _emailController.clear();
          _phoneController.clear();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${e.toString()}")));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Create New Contact", 
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)
              ),
              const SizedBox(height: 8),
              Text(
                "Store contact details securely",
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 32),
              _buildTextField(_nameController, "Full Name", Icons.person, (v) => v!.isEmpty ? "Name is required" : null),
              const SizedBox(height: 16),
              _buildTextField(_phoneController, "Phone Number", Icons.phone, (v) => v!.isEmpty ? "Phone is required" : null, keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildTextField(_emailController, "Email Address", Icons.email, null, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: _saveContact,
                child: const Text("Save Contact", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, String? Function(String?)? validator, {TextInputType? keyboardType}) {
    final theme = Theme.of(context);
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      style: TextStyle(color: theme.colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: theme.colorScheme.primary),
      ),
    );
  }
}
