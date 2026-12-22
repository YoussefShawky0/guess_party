import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/data/models/player_model.dart';

Map<String, dynamic> _json([Map<String, dynamic> extra = const {}]) => {
  'id': 'p1',
  'room_id': 'r1',
  'user_id': 'u1',
  'username': 'Sam',
  'score': 0,
  'is_host': false,
  ...extra,
};

void main() {
  test('parses avatar_id', () {
    final model = PlayerModel.fromJson(_json({'avatar_id': 'a12'}));
    expect(model.avatarId, 'a12');
    expect(model.toEntity().avatarId, 'a12');
    expect(model.toJson()['avatar_id'], 'a12');
  });

  test('avatar_id is optional (old rows and old servers)', () {
    expect(PlayerModel.fromJson(_json()).avatarId, isNull);
    expect(PlayerModel.fromJson(_json({'avatar_id': null})).avatarId, isNull);
  });
}
