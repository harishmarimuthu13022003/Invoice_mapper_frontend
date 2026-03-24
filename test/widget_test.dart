// Basic Flutter widget test for Invoice Mapper app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:invoice_mapper/main.dart';

void main() {
  testWidgets('Login screen renders correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const InvoiceMapperApp());

    // Verify that the login screen renders with key elements
    expect(find.text('AI Invoice Mapper'), findsOneWidget);
    expect(find.text('Sensible Care Invoice Processing System'), findsOneWidget);
    expect(find.text('Select Your Role'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
