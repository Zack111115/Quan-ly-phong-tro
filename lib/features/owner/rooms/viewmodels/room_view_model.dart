import 'package:flutter/foundation.dart';

import 'package:roomease/features/owner/rooms/models/room_model.dart';
import 'package:roomease/features/owner/rooms/repositories/room_repository.dart';

class RoomViewModel extends ChangeNotifier {
  final RoomRepository _repository;

  bool _isSaving = false;
  bool _isDisposed = false;

  RoomViewModel({RoomRepository? repository})
    : _repository = repository ?? RoomRepository();

  bool get isSaving => _isSaving;

  Stream<List<RoomModel>> watchRooms(String propertyId) {
    return _repository.watchRooms(propertyId);
  }

  Future<void> validateCanAddRoom(String propertyId) async {
    await _repository.validateCanAddRoom(propertyId);
  }

  Future<void> addRoom(RoomModel room) async {
    await _execute(() async {
      await _repository.addRoom(room);
    });
  }

  Future<void> updateRoom(RoomModel room) async {
    await _execute(() async {
      await _repository.updateRoom(room);
    });
  }

  Future<void> updateRoomStatus(String roomId, String newStatus) async {
    await _execute(() async {
      await _repository.updateRoomStatus(roomId: roomId, newStatus: newStatus);
    });
  }

  Future<void> toggleRoomPublic(String roomId, bool isPublic) async {
    await _execute(() async {
      await _repository.toggleRoomPublic(roomId: roomId, isPublic: isPublic);
    });
  }

  Stream<List<RoomModel>> watchPublicRooms() {
    return _repository.watchPublicRooms();
  }

  Future<void> deleteRoom(String roomId) async {
    await _execute(() async {
      await _repository.deleteRoom(roomId);
    });
  }

  Future<void> _execute(Future<void> Function() action) async {
    if (_isDisposed) {
      throw StateError('RoomViewModel đã được giải phóng.');
    }

    if (_isSaving) {
      throw StateError('Một thao tác khác đang được thực hiện.');
    }

    _isSaving = true;
    notifyListeners();

    try {
      await action();
    } finally {
      _isSaving = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
