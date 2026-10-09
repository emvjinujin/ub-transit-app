import 'package:flutter/foundation.dart';

import 'travel_data.dart';

class TravelSearch extends ChangeNotifier {
  String originId = 'ub';
  String? destinationId;
  TravelMode? mode;
  TravelSort sort = TravelSort.fastest;
  DateTime date = DateUtilsWithoutMaterial.today();
  String query = '';

  void configure({required String originId, String? destinationId, TravelMode? mode, required DateTime date, String query = ''}) {
    this.originId = originId;
    this.destinationId = destinationId;
    this.mode = mode;
    this.date = date;
    this.query = query;
    notifyListeners();
  }

  void setMode(TravelMode? value) { mode = value; notifyListeners(); }
  void setSort(TravelSort value) { sort = value; notifyListeners(); }
  void setQuery(String value) { query = value; notifyListeners(); }

  List<TravelJourney> get results => filterTravelJourneys(
    originId: originId,
    destinationId: destinationId,
    mode: mode,
    sort: sort,
    query: query,
  );
}

abstract final class DateUtilsWithoutMaterial {
  static DateTime today() { final now = DateTime.now(); return DateTime(now.year, now.month, now.day); }
}
