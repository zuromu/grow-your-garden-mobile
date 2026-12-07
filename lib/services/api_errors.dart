import 'dart:convert';

import 'package:http/http.dart' as http;

import 'event_service.dart' show ApiException;

/// Turns a Django error body into an ApiException. Field errors look like
/// {"username": ["That username is taken."]}, and form wide errors like
/// {"non_field_errors": ["Wrong username or password."]} or {"detail": "Not found."}.
ApiException apiErrorFrom(http.Response response) {
  final status = response.statusCode;
  Object? body;
  try {
    body = jsonDecode(response.body);
  } catch (_) {
    body = null;
  }
  if (body is Map<String, dynamic>) {
    final fields = <String, String>{};
    String? general;
    body.forEach((key, value) {
      final message = _firstMessage(value);
      if (message == null) return;
      if (key == 'non_field_errors' || key == 'detail') {
        general ??= message;
      } else {
        fields[key] = message;
      }
    });
    if (general != null || fields.isNotEmpty) {
      return ApiException(
        general ?? fields.values.first,
        statusCode: status,
        fieldErrors: fields,
      );
    }
  }
  if (status == 429) return ApiException('Too many tries. Please wait a moment.', statusCode: status);
  return ApiException('Something went wrong. Please try again.', statusCode: status);
}

String? _firstMessage(Object? value) {
  if (value is String) return value;
  if (value is List && value.isNotEmpty) return value.first.toString();
  return null;
}
