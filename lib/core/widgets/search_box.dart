import 'dart:async';

import 'package:flutter/material.dart';

/// Reports the text after a short pause in typing.
class SearchBox extends StatefulWidget {
  const SearchBox({required this.hint, required this.onSearch, super.key});

  final String hint;
  final ValueChanged<String> onSearch;

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  final _text = TextEditingController();
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _changed(String value) {
    setState(() {}); // shows or hides the clear button
    _pause?.cancel();
    _pause = Timer(
      const Duration(milliseconds: 400),
      () => widget.onSearch(value.trim()),
    );
  }

  void _searchNow(String value) {
    _pause?.cancel();
    widget.onSearch(value.trim());
  }

  void _clear() {
    setState(_text.clear);
    _searchNow('');
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: TextField(
          controller: _text,
          onChanged: _changed,
          onSubmitted: _searchNow,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          textAlignVertical: TextAlignVertical.center,
          maxLength: 100, // the server's limit
          decoration: InputDecoration(
            hintText: widget.hint,
            counterText: '',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _text.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: _clear,
                  ),
          ),
        ),
      ),
    ),
  );
}
