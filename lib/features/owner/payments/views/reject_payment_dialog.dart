import 'package:material_ui/material_ui.dart';

/// Hộp thoại nhập lý do từ chối giao dịch thanh toán.
class RejectPaymentDialog extends StatefulWidget {
  final String? description;
  final String? labelText;

  const RejectPaymentDialog({
    super.key,
    this.description,
    this.labelText,
  });

  @override
  State<RejectPaymentDialog> createState() => _RejectPaymentDialogState();
}

class _RejectPaymentDialogState extends State<RejectPaymentDialog> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textField = TextField(
      controller: _reasonController,
      maxLines: 3,
      maxLength: 300,
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: 'Nhập lý do...',
        border: const OutlineInputBorder(),
      ),
    );

    return AlertDialog(
      title: const Text('Từ chối giao dịch'),
      content: widget.description == null
          ? textField
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.description!),
                const SizedBox(height: 12),
                textField,
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(context, _reasonController.text.trim()),
          child: const Text('Từ chối'),
        ),
      ],
    );
  }
}
