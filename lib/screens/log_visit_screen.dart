import 'package:flutter/material.dart';

import '../data/visit.dart';

typedef SaveVisit =
    Future<void> Function(String name, VisitOutcome outcome, String note);

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({required this.onSave, super.key});
  final SaveVisit onSave;
  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _note = TextEditingController();
  VisitOutcome? _outcome;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await widget.onSave(_name.text, _outcome!, _note.text);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save on this phone. Your form is still here; please retry.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    'Another stop.\nA clear record.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Save it here, even without a signal.'),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Shop name',
                      hintText: 'e.g. Corner General Store',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a shop name'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<VisitOutcome>(
                    initialValue: _outcome,
                    decoration: const InputDecoration(
                      labelText: 'Visit outcome',
                    ),
                    items: VisitOutcome.values
                        .map(
                          (outcome) => DropdownMenuItem(
                            value: outcome,
                            child: Text(outcome.label),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _outcome = value),
                    validator: (value) =>
                        value == null ? 'Choose an outcome' : null,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _note,
                    enabled: !_saving,
                    maxLength: 1000,
                    minLines: 4,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      hintText: 'What would help on your next visit?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(_saving ? 'Saving on phone…' : 'Save visit'),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Saved on your phone first. Synced when a connection is available.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF626B65), fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
