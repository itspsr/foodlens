import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodlens/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
 testWidgets('first launch, consent-free manual path and progress page',(tester)async{
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const FoodLens());
  await tester.pumpAndSettle();
  expect(find.text('Get started'),findsOneWidget);
  await tester.tap(find.text('Get started'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Progress'));
  await tester.pumpAndSettle();
  expect(find.text('Your progress'),findsOneWidget);
  await tester.tap(find.text('30 days'));
  await tester.pumpAndSettle();
  expect(find.textContaining('last 30 days'),findsOneWidget);
 });
 testWidgets('previous saved meals survive restart and aggregate by day',(tester)async{
  final meal={'date':DateTime.now().toString(),'report':'','items':[{'name':'Chapati','grams':100,'protein':11.3,'fat':7.5,'carbs':46.4,'calories':297,'confidence':null}]};
  SharedPreferences.setMockInitialValues({'meals':jsonEncode([meal])});
  await tester.pumpWidget(const FoodLens());
  await tester.pumpAndSettle();
  expect(find.text('297 kcal'),findsOneWidget);
  expect(find.byType(NavigationBar),findsOneWidget);
 });
}
