import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

/// Handles all Firebase Phone Authentication operations
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  ConfirmationResult? _webConfirmationResult;

  // ─── Current user ──────────────────────────────────────────────────────────
  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => currentUser != null;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  UserModel? get currentUserModel {
    final user = currentUser;
    if (user == null) return null;
    return UserModel.fromFirebase(
      uid: user.uid,
      phoneNumber: user.phoneNumber ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }

  // ─── Development Mock Config ──────────────────────────────────────────────
  // Set to true to bypass real SMS sending
  static const bool _useMockAuth = true;
  String? _mockPhoneNumber;
  String? _lastMockCode;

  bool get useMockAuth => _useMockAuth;
  String? get lastMockCode => _lastMockCode;

  // ─── Phone Verification ────────────────────────────────────────────────────

  /// Starts phone number verification flow.
  /// [onCodeSent] is called with verificationId and resendToken when OTP is sent.
  /// [onError] is called with an error message on failure.
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String error) onError,
    void Function()? onAutoVerified,
    int? forceResendingToken,
  }) async {
    try {
      if (kDebugMode) {
        print('AU_LOG: Starting verification for $phoneNumber');
      }

      // ─── MOCK LOGIC ───
      if (_useMockAuth) {
        // Generate a random 6-digit code
        _lastMockCode = (Random().nextInt(900000) + 100000).toString();
        print('AU_LOG: Using Mock Auth Mode. Generated Code: $_lastMockCode');
        
        _mockPhoneNumber = phoneNumber;
        await Future.delayed(const Duration(seconds: 2));
        onCodeSent("mock_verification_id", 12345);
        return;
      }

      if (kIsWeb) {
        _webConfirmationResult = await _auth.signInWithPhoneNumber(phoneNumber);
        onCodeSent("web_verification_id", null);
        return;
      }

      // Native Platform (Android/iOS)
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        forceResendingToken: forceResendingToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          if (kDebugMode) print('AU_LOG: Verification completed automatically');
          await _auth.signInWithCredential(credential);
          onAutoVerified?.call();
        },
        verificationFailed: (FirebaseAuthException e) {
          if (kDebugMode) print('AU_LOG: Verification failed: ${e.code} - ${e.message}');
          
          String message;
          switch (e.code) {
            case 'invalid-phone-number':
              message = 'The phone number is invalid.';
              break;
            case 'too-many-requests':
              message = 'SMS limit exceeded. Please try again later.';
              break;
            case 'quota-exceeded':
              message = 'SMS quota for this project has been exceeded. Enabling billing or using Test Numbers solves this.';
              break;
            case 'captcha-check-failed':
              message = 'App verification (reCAPTCHA) failed. Please try again.';
              break;
            case 'app-not-authorized':
              message = 'App not authorized. Check SHA-1/SHA-256 in Firebase Console.';
              break;
            case 'internal-error':
              message = 'Internal Firebase error. Please try again later.';
              break;
            case 'network-request-failed':
              message = 'Network error. Please check your internet connection.';
              break;
            default:
              message = e.message ?? 'Verification failed. Please try again.';
          }
          onError(message);
        },
        codeSent: (String verificationId, int? resendToken) {
          if (kDebugMode) print('AU_LOG: Code sent. ID: $verificationId');
          onCodeSent(verificationId, resendToken);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          if (kDebugMode) print('AU_LOG: Code auto-retrieval timed out');
        },
      );
    } catch (e) {
      if (kDebugMode) print('AU_LOG: Unexpected error: $e');
      onError('An unexpected error occurred: $e');
    }
  }

  // ─── OTP Sign In ───────────────────────────────────────────────────────────

  /// Signs in using the OTP code and verificationId from [verifyPhoneNumber].
  /// Returns [UserModel] on success, throws on failure.
  Future<UserModel> signInWithOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    // ─── MOCK LOGIC ───
    if (_useMockAuth && verificationId == "mock_verification_id") {
      if (smsCode == _lastMockCode) {
        return UserModel(
          uid: "mock_user_123",
          phoneNumber: _mockPhoneNumber ?? "+919876543210",
          displayName: "Mock User",
        );
      } else {
        throw FirebaseAuthException(
          code: 'invalid-verification-code',
          message: 'The verification code is incorrect.',
        );
      }
    }

    UserCredential result;
    
    if (kIsWeb && _webConfirmationResult != null) {
      // Web OTP Confirmation
      result = await _webConfirmationResult!.confirm(smsCode);
    } else {
      // Native OTP Confirmation
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      result = await _auth.signInWithCredential(credential);
    }

    final user = result.user!;
    return UserModel.fromFirebase(
      uid: user.uid,
      phoneNumber: user.phoneNumber ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }

  // ─── Sign Out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
