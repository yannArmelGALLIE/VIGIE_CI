import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';

/// Zone de saisie libre partagée par les deux étapes du signalement.
///
/// Le texte n'est pas transmis : `POST /reports` n'a pas de champ pour une
/// description libre. Voir le README.
class NoteField extends StatefulWidget {
  const NoteField({
    required this.value,
    required this.onChanged,
    required this.hint,
    this.maxLength = 300,
    this.minLines = 3,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String hint;
  final int maxLength;
  final int minLines;

  @override
  State<NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<NoteField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(NoteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Le texte est partagé entre les deux étapes : on le reprend quand il a
    // changé ailleurs, sans déplacer le curseur pendant la frappe.
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: VigieColors.surfaceAlt,
      borderRadius: BorderRadius.circular(18),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    child: TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      minLines: widget.minLines,
      maxLines: widget.minLines + 2,
      maxLength: widget.maxLength,
      textCapitalization: TextCapitalization.sentences,
      style: vigieText(
        family: VigieFonts.jakarta,
        size: 15,
        weight: FontWeight.w500,
        height: 1.4,
      ),
      decoration: InputDecoration(
        border: InputBorder.none,
        counterStyle: vigieText(
          family: VigieFonts.jakarta,
          size: 11,
          weight: FontWeight.w600,
          color: VigieColors.slateAlt,
        ),
        hintText: widget.hint,
        hintStyle: vigieText(
          family: VigieFonts.jakarta,
          size: 15,
          weight: FontWeight.w500,
          color: VigieColors.slateAlt,
          height: 1.4,
        ),
      ),
    ),
  );
}
