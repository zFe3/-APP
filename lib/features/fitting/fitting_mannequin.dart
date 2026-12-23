/// 试衣间左栏模型的对外出口。
///
/// 实现与 R17 的人体模型绘制放在同一文件（`home/widgets/outfit_mannequin.dart`），
/// 直接复用私有 painter / 命中区 / 颜色解析，不改既有 `OutfitMannequin` 行为。
/// 页面从这里 import 即可拿到 `FittingMannequin`、拖拽提示与卡片色块解析。
library;

export '../home/widgets/outfit_mannequin.dart'
    show FittingMannequin, FittingDragFeedback, mannequinColorFromText;
