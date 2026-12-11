import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:roomease/core/utils/app_error_message.dart';
import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/tenant/rooms/repositories/tenant_room_repository.dart';

/// ViewModel hỗ trợ Tenant duyệt, tìm kiếm và lọc phòng công khai.
class TenantRoomViewModel extends ChangeNotifier {
  final TenantRoomRepository _repository;

  bool _isLoading = true;
  bool _isDisposed = false;
  String? _error;
  List<RoomModel> _allRooms = [];

  StreamSubscription<List<RoomModel>>? _subscription;

  String _searchQuery = '';
  int? _maxPrice;
  String _areaKeyword = '';

  TenantRoomViewModel({TenantRoomRepository? repository})
    : _repository = repository ?? TenantRoomRepository() {
    _loadRooms();
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  String get searchQuery => _searchQuery;
  int? get maxPrice => _maxPrice;
  String get areaKeyword => _areaKeyword;

  List<RoomModel> get allRooms => List.unmodifiable(_allRooms);

  /// Stream phòng công khai (để StreamBuilder rebuild khi dữ liệu thay đổi).
  Stream<List<RoomModel>> get roomsStream => _repository.watchPublicRooms();

  /// Danh sách đã được áp dụng tìm kiếm/lọc.
  List<RoomModel> get filteredRooms {
    final query = _searchQuery.toLowerCase();
    final max = _maxPrice;
    final area = _areaKeyword.toLowerCase();

    return _allRooms.where((room) {
      final matchesSearch =
          query.isEmpty ||
          room.roomCode.toLowerCase().contains(query) ||
          room.name.toLowerCase().contains(query) ||
          room.propertyName.toLowerCase().contains(query) ||
          room.propertyAddress.toLowerCase().contains(query);

      final matchesPrice = max == null || room.rentPrice <= max;

      final matchesArea =
          area.isEmpty || room.propertyAddress.toLowerCase().contains(area);

      return matchesSearch && matchesPrice && matchesArea;
    }).toList()
      ..sort((a, b) => a.rentPrice.compareTo(b.rentPrice));
  }

  void _loadRooms() {
    _isLoading = true;
    _error = null;
    _subscription?.cancel();
    notifyListeners();

    _subscription = _repository.watchPublicRooms().listen(
      (rooms) {
        _allRooms = rooms;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        _error = AppErrorMessage.format(error);
        notifyListeners();
      },
    );
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setMaxPrice(int? value) {
    _maxPrice = value;
    notifyListeners();
  }

  void setAreaKeyword(String value) {
    _areaKeyword = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _maxPrice = null;
    _areaKeyword = '';
    notifyListeners();
  }

  Future<void> refresh() async {
    _loadRooms();
  }

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
