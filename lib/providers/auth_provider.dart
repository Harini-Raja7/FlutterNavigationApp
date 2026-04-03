import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

// ─── Service provider ────────────────────────────────────────────────────────
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

// ─── Auth state stream ────────────────────────────────────────────────────────
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

// ─── Phone Auth State ─────────────────────────────────────────────────────────
enum PhoneAuthStep { idle, loading, codeSent, verifying, success, error }

class PhoneAuthState {
  final PhoneAuthStep step;
  final String? verificationId;
  final int? resendToken;
  final String? errorMessage;
  final UserModel? user;

  const PhoneAuthState({
    this.step = PhoneAuthStep.idle,
    this.verificationId,
    this.resendToken,
    this.errorMessage,
    this.user,
  });

  PhoneAuthState copyWith({
    PhoneAuthStep? step,
    String? verificationId,
    int? resendToken,
    String? errorMessage,
    UserModel? user,
  }) {
    return PhoneAuthState(
      step: step ?? this.step,
      verificationId: verificationId ?? this.verificationId,
      resendToken: resendToken ?? this.resendToken,
      errorMessage: errorMessage ?? this.errorMessage,
      user: user ?? this.user,
    );
  }
}

class PhoneAuthNotifier extends StateNotifier<PhoneAuthState> {
  final AuthService _authService;

  PhoneAuthNotifier(this._authService) : super(const PhoneAuthState());

  /// Send OTP to [phoneNumber]
  Future<void> sendOtp(String phoneNumber) async {
    state = state.copyWith(step: PhoneAuthStep.loading);

    await _authService.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      forceResendingToken: state.resendToken,
      onCodeSent: (verificationId, resendToken) {
        state = state.copyWith(
          step: PhoneAuthStep.codeSent,
          verificationId: verificationId,
          resendToken: resendToken,
        );
      },
      onError: (error) {
        state = state.copyWith(
          step: PhoneAuthStep.error,
          errorMessage: error,
        );
      },
      onAutoVerified: () {
        final user = _authService.currentUserModel;
        state = state.copyWith(step: PhoneAuthStep.success, user: user);
      },
    );
  }

  /// Verify OTP [smsCode] against stored verificationId
  Future<void> verifyOtp(String smsCode) async {
    if (state.verificationId == null) return;
    state = state.copyWith(step: PhoneAuthStep.verifying);

    try {
      final user = await _authService.signInWithOtp(
        verificationId: state.verificationId!,
        smsCode: smsCode,
      );
      state = state.copyWith(step: PhoneAuthStep.success, user: user);
    } on FirebaseAuthException catch (e) {
      String message = e.message ?? 'Invalid OTP. Please try again.';
      if (e.code == 'invalid-verification-code') {
        message = 'Incorrect OTP. Please check and retry.';
      }
      state = state.copyWith(step: PhoneAuthStep.error, errorMessage: message);
    } catch (_) {
      state = state.copyWith(
        step: PhoneAuthStep.error,
        errorMessage: 'Verification failed. Please try again.',
      );
    }
  }

  /// Reset to idle state
  void reset() => state = const PhoneAuthState();

  Future<void> signOut() async {
    await _authService.signOut();
    reset();
  }
}

final phoneAuthProvider =
    StateNotifierProvider<PhoneAuthNotifier, PhoneAuthState>((ref) {
  return PhoneAuthNotifier(ref.watch(authServiceProvider));
});
