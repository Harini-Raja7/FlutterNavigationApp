/// App-wide string constants
class AppStrings {
  AppStrings._();

  static const String appName = 'NavFlow';
  static const String tagline = 'Navigate the World';

  // Auth
  static const String enterPhone = 'Enter your phone number';
  static const String phoneHint = '+1 (555) 000-0000';
  static const String sendOtp = 'Send OTP';
  static const String verifyOtp = 'Verify OTP';
  static const String enterOtp = 'Enter verification code';
  static const String otpSentTo = 'Code sent to ';
  static const String resendOtp = 'Resend code';
  static const String resendIn = 'Resend in ';
  static const String verifying = 'Verifying...';
  static const String verified = 'Verified!';
  static const String invalidOtp = 'Invalid OTP. Please try again.';
  static const String phoneRequired = 'Phone number is required';
  static const String phoneInvalid = 'Enter a valid phone number';

  // Location
  static const String myLocation = 'My Location';
  static const String selectLocation = 'Select Location';
  static const String confirmLocation = 'Confirm Location';
  static const String searchDestination = 'Search destination...';
  static const String startNavigation = 'Start Navigation';
  static const String fetchingLocation = 'Fetching location...';
  static const String unknownAddress = 'Unknown location';
  static const String locationPermissionTitle = 'Location Access Needed';
  static const String locationPermissionBody =
      'NavFlow needs your location to show the map and provide navigation.';
  static const String allowLocation = 'Allow Location';
  static const String openSettings = 'Open Settings';

  // Navigation / Route
  static const String distance = 'Distance';
  static const String eta = 'ETA';
  static const String routeFound = 'Route found';

  // Errors
  static const String genericError = 'Something went wrong. Please try again.';
  static const String noInternet = 'No internet connection.';
  static const String mapKeyMissing = 'Google Maps API key not configured.';
}
