import 'package:extended_text_library/extended_text_library.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

TextSpan _mention() => TextSpan(children: <InlineSpan>[
      const TextSpan(text: 'a '),
      SpecialTextSpan(text: '@', actualText: '@Alice', start: 2),
      const TextSpan(text: ' z'),
    ]);

void main() {
  test('special text round trips between source and displayed selection', () {
    final TextSpan span = _mention();
    expect(ExtendedTextLibraryUtils.hasSpecialText(span), isTrue);
    expect(span.toPlainText(), 'a @ z');
    expect(ExtendedTextLibraryUtils.textSpanToActualText(span), 'a @Alice z');

    const TextSelection source = TextSelection(baseOffset: 0, extentOffset: 10);
    final TextSelection displayed = ExtendedTextLibraryUtils
        .convertTextInputSelectionToTextPainterSelection(span, source);
    expect(displayed, const TextSelection(baseOffset: 0, extentOffset: 5));
    expect(
      ExtendedTextLibraryUtils.convertTextPainterSelectionToTextInputSelection(
          span, displayed),
      source,
    );
  });

  test('an atomic span moves the caret to its boundaries', () {
    final TextSpan span = _mention();
    expect(
      ExtendedTextLibraryUtils.makeSureCaretNotInSpecialText(
          span, const TextPosition(offset: 3)),
      const TextPosition(offset: 2),
    );
    expect(
      ExtendedTextLibraryUtils.makeSureCaretNotInSpecialText(
          span, const TextPosition(offset: 7)),
      const TextPosition(offset: 8),
    );
  });

  test('backspacing in an atomic span removes the whole source mention', () {
    const TextEditingValue oldValue = TextEditingValue(
      text: 'a @Alice z',
      selection: TextSelection.collapsed(offset: 8),
    );
    const TextEditingValue partialDelete = TextEditingValue(
      text: 'a @Alic z',
      selection: TextSelection.collapsed(offset: 7),
    );
    final TextEditingValue result =
        ExtendedTextLibraryUtils.handleSpecialTextSpanDelete(
            partialDelete, oldValue, _mention(), null);
    expect(result.text, 'a  z');
    expect(result.selection, const TextSelection.collapsed(offset: 2));
  });

  testWidgets('extended widget span records the real laid-out placeholder size',
      (WidgetTester tester) async {
    final ExtendedWidgetSpan widgetSpan = ExtendedWidgetSpan(
      actualText: '[icon]',
      start: 1,
      child: const SizedBox(width: 18, height: 12),
    );
    final TextPainter painter = TextPainter(
      text: TextSpan(children: <InlineSpan>[
        const TextSpan(text: 'a'),
        widgetSpan,
      ]),
      textDirection: TextDirection.ltr,
    );
    addTearDown(painter.dispose);
    painter.setPlaceholderDimensions(<PlaceholderDimensions>[
      const PlaceholderDimensions(
        size: Size(18, 12),
        alignment: PlaceholderAlignment.bottom,
      ),
    ]);
    painter.layout();
    expect(widgetSpan.size, const Size(18, 12));
    expect(painter.inlinePlaceholderBoxes!.single.toRect().size,
        const Size(18, 12));
    expect(widgetSpan.start, 1);
    expect(widgetSpan.end, 7);
    expect(ExtendedTextLibraryUtils.textSpanToActualText(painter.text!),
        'a[icon]');
  });
}
