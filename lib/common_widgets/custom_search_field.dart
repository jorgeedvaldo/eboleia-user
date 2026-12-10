import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/core/theme/app_theme.dart';


class CustomSearchField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final bool fillColor;
  final Function(String) onChanged;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  const CustomSearchField({super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.fillColor = false,
    this.focusNode,
    this.onTap
  });

  @override
  State<CustomSearchField> createState() => _CustomSearchFieldState();
}

class _CustomSearchFieldState extends State<CustomSearchField> {
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode => widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_refresh);
    widget.controller.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant CustomSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_refresh);
      _focusNode.addListener(_refresh);
    }
    if(oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_refresh);
    widget.controller.removeListener(_refresh);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _refresh() {
    if(mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle style = textRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyMedium!.color);
    // A text field can't end in '…', so while it is not being edited a plain one-line label
    // with an ellipsis is drawn over it; taps still reach the field underneath.
    final bool showSummary = !_focusNode.hasFocus && widget.controller.text.isNotEmpty;

    return Row(children: [
      Expanded(
        child: Stack(alignment: AlignmentDirectional.centerStart, children: [
          TextField(
            cursorColor: Theme.of(context).accentTextColor,
            controller: widget.controller,
            focusNode: _focusNode,
            textInputAction: TextInputAction.search,
            enabled: true,
            onTap: widget.onTap,
            style: showSummary ? style.copyWith(color: Colors.transparent) : style,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.5)),
              filled: widget.fillColor,
              fillColor: Theme.of(context).cardColor,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              focusedBorder:const OutlineInputBorder(
                borderSide: BorderSide(color: Colors.transparent, width: 0)),
              enabledBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Colors.transparent, width: 0)),

            ),
            onChanged: widget.onChanged,
          ),

          if(showSummary)
            IgnorePointer(child: ExcludeSemantics(child: Text(
              widget.controller.text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis,
            ))),
        ]),
      ),
    ],);
  }
}
