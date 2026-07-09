import '../../domain/entities/asset.dart';

class AssetModel extends Asset {
  AssetModel({
    required super.id,
    required super.color,
    required super.size,
    required super.owner,
    required super.appraisedValue,
  });

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: (json['ID'] ??
              json['id'] ??
              json['assetID'] ??
              json['AssetID'] ??
              json['key'] ??
              json['Key'] ??
              '')
          .toString(),
      color: (json['Color'] ?? json['color'] ?? '').toString(),
      size: int.tryParse((json['Size'] ?? json['size'] ?? '0').toString()) ?? 0,
      owner: (json['Owner'] ?? json['owner'] ?? '').toString(),
      appraisedValue: int.tryParse((json['AppraisedValue'] ?? json['appraisedValue'] ?? '0').toString()) ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ID': id,
      'Color': color,
      'Size': size,
      'Owner': owner,
      'AppraisedValue': appraisedValue,
    };
  }
}
