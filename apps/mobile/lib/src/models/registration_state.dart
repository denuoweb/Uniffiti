class RegistrationState {
  const RegistrationState({
    required this.isRegistered,
    required this.availableUniversityIds,
  });

  final bool isRegistered;
  final List<String> availableUniversityIds;
}
