import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roomease/features/owner/properties/models/property_model.dart';
import 'package:roomease/features/owner/properties/repositories/property_repository.dart';
import 'package:roomease/features/owner/properties/views/property_form_dialog.dart';
import 'package:roomease/features/owner/rooms/repositories/room_repository.dart';

void main() {
  group('Room capacity business rules', () {
    test('RoomRepository.validateRoomCapacity allows adding while under totalRooms', () {
      expect(
        () => RoomRepository.validateRoomCapacity(
          currentRoomCount: 0,
          totalRooms: 10,
        ),
        returnsNormally,
      );
      expect(
        () => RoomRepository.validateRoomCapacity(
          currentRoomCount: 9,
          totalRooms: 10,
        ),
        returnsNormally,
      );
    });

    test('RoomRepository.validateRoomCapacity throws when property reaches or exceeds totalRooms', () {
      expect(
        () => RoomRepository.validateRoomCapacity(
          currentRoomCount: 10,
          totalRooms: 10,
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('giới hạn tối đa 10 phòng'),
          ),
        ),
      );
      expect(
        () => RoomRepository.validateRoomCapacity(
          currentRoomCount: 11,
          totalRooms: 10,
        ),
        throwsException,
      );
      expect(
        () => RoomRepository.validateRoomCapacity(
          currentRoomCount: 0,
          totalRooms: 0,
        ),
        throwsException,
      );
    });

    test('PropertyRepository.validateTotalRooms rejects reducing below existing rooms', () {
      expect(
        () => PropertyRepository.validateTotalRooms(
          totalRooms: 5,
          occupiedRooms: 0,
          existingRoomCount: 8,
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('8 phòng'),
          ),
        ),
      );

      expect(
        () => PropertyRepository.validateTotalRooms(
          totalRooms: 8,
          occupiedRooms: 2,
          existingRoomCount: 8,
        ),
        returnsNormally,
      );
    });

    testWidgets(
      'PropertyFormDialog validates totalRooms against createdRoomsCount',
      (WidgetTester tester) async {
        PropertyFormValues? submittedValues;

        final property = PropertyModel(
          id: 'prop-1',
          ownerId: 'owner-1',
          name: 'Nhà trọ Hạnh Phúc',
          address: '123 Lê Lợi',
          totalRooms: 10,
          occupiedRooms: 2,
          referenceRent: 2500000,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    showDialog<PropertyFormValues>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => PropertyFormDialog(
                        property: property,
                        createdRoomsCount: 8,
                        onError: (_) {},
                        onSubmit: (values) async {
                          submittedValues = values;
                        },
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final roomsField = find.widgetWithText(TextFormField, '10');
        await tester.enterText(roomsField, '6');
        await tester.tap(find.text('Lưu thay đổi'));
        await tester.pumpAndSettle();

        expect(find.text('Không thể ít hơn số phòng đã tạo (8).'), findsOneWidget);
        expect(submittedValues, isNull);

        await tester.enterText(
          find.widgetWithText(TextFormField, '6'),
          '8',
        );
        await tester.tap(find.text('Lưu thay đổi'));
        await tester.pumpAndSettle();

        expect(submittedValues?.totalRooms, 8);
      },
    );
  });
}
