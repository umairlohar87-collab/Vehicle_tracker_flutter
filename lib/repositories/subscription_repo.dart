import '../models/subscription.dart';
import '../services/api_client.dart';

class SubscriptionRepo {
  /// The user's subscription; the backend creates a Free one if missing.
  Future<Subscription> mine() async {
    final res = await ApiClient.instance.get('/api/subscription') as Map<String, dynamic>;
    return Subscription.fromJson(res['subscription'] as Map<String, dynamic>);
  }
}
