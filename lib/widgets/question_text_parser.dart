import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class QuestionTextParser {
  static final RegExp _imgRegExp = RegExp(r"""<img[^>]+src=['"]images/([^'"]+)['"][^>]*>""");
  static final RegExp _htmlTagRegExp = RegExp(r"""<[^>]+>""");

  /// Extracts the filename of the SVG image if present (e.g. 'vis_3f2bc42c.svg').
  static String? getSvgPath(String rawText) {
    final match = _imgRegExp.firstMatch(rawText);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  /// Removes the img tag and translates standard <br> tags to newlines, stripping other HTML markup.
  static String getCleanText(String rawText) {
    // Remove the img tag completely
    String textWithoutImg = rawText.replaceAll(_imgRegExp, '');
    // Replace <br> with newlines, then strip other HTML tags
    String textWithNewlines = textWithoutImg.replaceAll(RegExp(r"<br\s*/?>", caseSensitive: false), '\n');
    return textWithNewlines.replaceAll(_htmlTagRegExp, '').trim();
  }

  /// Helper widget to build the question description with its optional SVG image.
  static Widget buildQuestionContent(String rawText, {required TextStyle textStyle, double maxImageHeight = 200}) {
    final cleanText = getCleanText(rawText);
    final svgFileName = getSvgPath(rawText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(cleanText, style: textStyle),
        if (svgFileName != null) ...[
          const SizedBox(height: 16),
          Center(
            child: Container(
              constraints: BoxConstraints(maxHeight: maxImageHeight),
              child: SvgPicture.asset(
                'assets/images/$svgFileName',
                placeholderBuilder: (BuildContext context) => const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
