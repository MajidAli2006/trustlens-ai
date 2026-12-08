import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../domain/activity_feed.dart';
import '../../domain/activity_item.dart';

/// Exposes the unified activity feed as reactive state for the dashboard and
/// history list. Seeds with the feed's current items, then follows updates from
/// both histories.
class ActivityCubit extends Cubit<List<ActivityItem>> {
  ActivityCubit(this._feed) : super(const []) {
    emit(_feed.items);
    _subscription = _feed.watch().listen(emit);
  }

  final ActivityFeed _feed;
  late final StreamSubscription<List<ActivityItem>> _subscription;

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
