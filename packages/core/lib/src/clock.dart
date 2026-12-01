/// 「现在几点」的钟。真正的 App 用 [DateTime.now]；示范资料用 [clockFrom]
typedef Clock = DateTime Function();

/// 从 [anchor] 开始走的钟：叫这个函数的那一刻是 [anchor]，之后跟真的时间一样往前走。
/// 示范资料用（anchor = 样本导出的时间）：样本里的日期是固定的，「现在」也要固定在那附近，
/// 不然过几个月「试用还有 14 天」会变成「已到期」、「等了 10 分钟」会变成「等了 90 天」
Clock clockFrom(DateTime anchor) {
  final running = Stopwatch()..start();
  return () => anchor.add(running.elapsed);
}
