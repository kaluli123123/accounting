import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';

/// 共享(家庭空间)骨架。对应 docs/architecture.md 5.2 节的账户级归属隔离模型：
/// 成员可拥有私有账户和共同账户，修改记录留痕但不需要审批。
class FamilyPage extends StatelessWidget {
  const FamilyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('我的家庭 / 朋友', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                      SizedBox(height: 4.h),
                      Text('3 位成员 · 共享账本',
                          style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
                    ],
                  ),
                ),
                FilledButton.tonal(
                    onPressed: () {}, child: Text('邀请', style: TextStyle(fontSize: 13.sp))),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(2.w, 18.h, 2.w, 8.h),
          child: Text('最近共享支出', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
        ),
        Card(
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('晚餐 · 你支付', style: TextStyle(fontSize: 14.sp)),
                    Text('-¥ 260', style: TextStyle(fontSize: 14.sp)),
                  ],
                ),
                SizedBox(height: 8.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('水电费 · Alex 支付', style: TextStyle(fontSize: 14.sp)),
                    Text('-¥ 480', style: TextStyle(fontSize: 14.sp)),
                  ],
                ),
                SizedBox(height: 10.h),
                Text('修改会记录操作者与时间，不需要审批',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.sp)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
