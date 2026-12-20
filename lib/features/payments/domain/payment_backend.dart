enum PaymentStatus {
  pending,
  verified,
  failed;

  static PaymentStatus fromValue(Object? value) {
    return switch (value) {
      'pending' => PaymentStatus.pending,
      'verified' => PaymentStatus.verified,
      'failed' => PaymentStatus.failed,
      _ => throw FormatException('Unsupported payment status: $value'),
    };
  }
}

class PaymentCheckout {
  const PaymentCheckout({
    required this.providerReference,
    required this.checkoutUrl,
  });

  final String providerReference;
  final Uri checkoutUrl;
}

abstract interface class PaymentBackend {
  Future<PaymentCheckout> createCheckout({required String courseId});

  Future<PaymentStatus> getStatus({required String providerReference});
}
