import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design_system/components/gr8_icon.dart';
import '../../learning/domain/learning.dart';
import '../domain/assessment.dart';
import 'assessment_bloc.dart';

String assessmentLabel(AssessmentMode mode) => switch (mode) {
  AssessmentMode.exercise => 'تمرین',
  AssessmentMode.quiz => 'آزمون کوتاه',
  AssessmentMode.exam => 'آزمون',
};

String learningProblemLabel(LearningProblem? problem) => switch (problem) {
  LearningProblem.denied => 'دسترسی مجاز نیست',
  LearningProblem.expired => 'زمان یا مجوز منقضی شده است',
  LearningProblem.conflict => 'اطلاعات در دستگاه دیگری تغییر کرده است',
  LearningProblem.limit => 'تعداد تلاش‌ها به پایان رسیده است',
  LearningProblem.invalid => 'پاسخ دریافتی قابل تأیید نیست',
  _ => 'ارتباط برقرار نیست؛ دوباره تلاش کنید',
};

class AssessmentPage extends StatefulWidget {
  const AssessmentPage({required this.createBloc, this.onResult, super.key});
  final AssessmentBloc Function() createBloc;
  final VoidCallback? onResult;

  @override
  State<AssessmentPage> createState() => _AssessmentPageState();
}

class _AssessmentPageState extends State<AssessmentPage>
    with WidgetsBindingObserver {
  late AssessmentBloc _bloc;
  int _index = 0;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bloc = widget.createBloc();
    unawaited(_bloc.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_bloc.block(LearningProblem.unavailable));
    }
  }

  Future<void> _retry() async {
    if (_retrying) return;
    _retrying = true;
    await _bloc.close();
    if (!mounted) return;
    setState(() {
      _bloc = widget.createBloc();
      _index = 0;
      _retrying = false;
    });
    unawaited(_bloc.start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!_retrying) unawaited(_bloc.close());
    super.dispose();
  }

  Future<void> _confirm(AssessmentState state) async {
    if (state.frozen) {
      await _bloc.submit();
      return;
    }
    final count = state.definition!.questions.length;
    final answered = _answered(state);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ارسال نهایی پاسخ‌ها'),
        content: Text(
          '$answered پاسخ از $count سؤال ثبت شده است. پس از ارسال، امکان ویرایش وجود ندارد.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ادامه آزمون'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ارسال نهایی'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _bloc.submit();
  }

  int _answered(AssessmentState state) => state.answers.values
      .where((answer) => answer.option != null || answer.text.trim().isNotEmpty)
      .length;

  String _time(Duration value) {
    final seconds = value.inSeconds;
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AssessmentBloc, AssessmentState>(
    bloc: _bloc,
    listenWhen: (previous, next) =>
        next.attempt?.stage == AttemptStage.graded &&
        (previous.attempt?.stage != AttemptStage.graded ||
            previous.attempt?.id != next.attempt?.id),
    listener: (_, _) => widget.onResult?.call(),
    builder: (context, state) {
      final theme = Theme.of(context);
      if (state.stage == AssessmentStage.blocked) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Gr8Icon(Gr8Glyph.lock, size: 32),
                const SizedBox(height: 12),
                Text(learningProblemLabel(state.problem)),
                OutlinedButton(
                  onPressed: _retry,
                  child: const Text('بررسی دوباره دسترسی'),
                ),
              ],
            ),
          ),
        );
      }
      if (state.stage == AssessmentStage.loading) {
        return Center(
          child: state.problem == null
              ? const CircularProgressIndicator()
              : OutlinedButton(
                  onPressed: state.busy ? null : _bloc.refresh,
                  child: const Text('تلاش دوباره'),
                ),
        );
      }
      final overview = state.overview!;
      final definition = state.definition;
      final attempt = state.attempt;
      if (state.stage == AssessmentStage.active &&
          definition != null &&
          attempt != null) {
        final index = _index.clamp(0, definition.questions.length - 1).toInt();
        final question = definition.questions[index];
        final expired =
            state.remaining != null && state.remaining! <= Duration.zero;
        final editable = !state.busy && !state.frozen && !expired;
        return Column(
          children: [
            if (state.busy) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'سؤال ${index + 1} از ${definition.questions.length}',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (state.remaining != null)
                    Text(
                      _time(state.remaining!),
                      key: const Key('assessment-timer'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: expired
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                      ),
                    ),
                  Text('${_answered(state)} پاسخ'),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (var i = 0; i < definition.questions.length; i++)
                        ChoiceChip(
                          label: Text('${i + 1}'),
                          selected: i == index,
                          onSelected: (_) => setState(() => _index = i),
                          avatar:
                              state.answers[definition.questions[i].id] != null
                              ? const Gr8Icon(Gr8Glyph.check, size: 13)
                              : null,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'پاسخ‌های ارسال‌نشده با خروج از درس حفظ نمی‌شوند.',
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${question.points} امتیاز',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            question.prompt,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          if (question.options.isEmpty)
                            _EssayField(
                              key: ValueKey((attempt.id, question.id)),
                              initial: state.answers[question.id]?.text ?? '',
                              enabled: editable,
                              onChanged: (value) => _bloc.answer(
                                LearnerAnswer(question.id, text: value),
                              ),
                            )
                          else
                            for (final option in question.options)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  key: ValueKey(option.id),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(
                                      color: theme.colorScheme.outlineVariant,
                                    ),
                                  ),
                                  selected:
                                      state.answers[question.id]?.option ==
                                      option.id,
                                  selectedTileColor:
                                      theme.colorScheme.primaryContainer,
                                  leading:
                                      state.answers[question.id]?.option ==
                                          option.id
                                      ? const Gr8Icon(Gr8Glyph.check)
                                      : Container(
                                          width: 20,
                                          height: 20,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: theme.colorScheme.outline,
                                            ),
                                          ),
                                        ),
                                  title: Text(option.label),
                                  enabled: editable,
                                  onTap: editable
                                      ? () => _bloc.answer(
                                          LearnerAnswer(
                                            question.id,
                                            option: option.id,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                  if (state.problem != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(learningProblemLabel(state.problem)),
                    ),
                  if (state.frozen)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'ارسال قبلی تأیید نشده است. پاسخ‌ها ثابت مانده‌اند؛ ارسال همان پاسخ‌ها را دوباره بررسی کنید.',
                      ),
                    ),
                  if (expired || state.frozen)
                    OutlinedButton(
                      onPressed: state.busy ? null : _bloc.refresh,
                      child: const Text('بررسی وضعیت آزمون'),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: index > 0
                        ? () => setState(() => _index = index - 1)
                        : null,
                    child: const Text('سؤال قبل'),
                  ),
                  OutlinedButton(
                    onPressed: index < definition.questions.length - 1
                        ? () => setState(() => _index = index + 1)
                        : null,
                    child: const Text('سؤال بعد'),
                  ),
                  FilledButton(
                    key: const Key('assessment-submit'),
                    onPressed: !state.busy && (!expired || state.frozen)
                        ? () => _confirm(state)
                        : null,
                    child: Text(
                      state.frozen ? 'بررسی ارسال مجدد' : 'ارسال پاسخ‌ها',
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Gr8Icon(
                    attempt?.stage == AttemptStage.graded
                        ? Gr8Glyph.check
                        : Gr8Glyph.note,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  assessmentLabel(overview.mode),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                if (attempt?.result case final result?)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            result.passed ? 'قبول شده‌اید' : 'حد نصاب کسب نشده',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${result.earned} / ${result.possible}',
                            style: theme.textTheme.headlineMedium,
                          ),
                          const Text('نتیجه تأییدشده سرور'),
                        ],
                      ),
                    ),
                  )
                else if (attempt?.stage == AttemptStage.submitted)
                  const Text(
                    'پاسخ‌ها ثبت شدند؛ در انتظار تصحیح مدرس.',
                    textAlign: TextAlign.center,
                  )
                else if (attempt?.stage == AttemptStage.invalidated)
                  const Text(
                    'این تلاش پایان یافته است.',
                    textAlign: TextAlign.center,
                  )
                else
                  const Text(
                    'پیش از شروع، زمان و تعداد تلاش‌ها را بررسی کنید.',
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 16),
                Text(
                  'تلاش‌ها: ${overview.allocated} از ${overview.maxAttempts}',
                ),
                Text(
                  overview.duration == Duration.zero
                      ? 'بدون محدودیت زمانی'
                      : 'زمان: ${_time(overview.duration)}',
                ),
                if (state.problem != null)
                  Text(learningProblemLabel(state.problem)),
                const SizedBox(height: 16),
                if (state.busy) const LinearProgressIndicator(),
                if (attempt?.stage != AttemptStage.submitted &&
                    overview.allocated < overview.maxAttempts)
                  FilledButton(
                    key: const Key('assessment-start'),
                    onPressed: state.busy
                        ? null
                        : () {
                            setState(() => _index = 0);
                            unawaited(_bloc.begin());
                          },
                    child: Text(attempt == null ? 'شروع آزمون' : 'تلاش جدید'),
                  ),
                OutlinedButton(
                  onPressed: state.busy ? null : _bloc.refresh,
                  child: const Text('به‌روزرسانی وضعیت'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _EssayField extends StatefulWidget {
  const _EssayField({
    required this.initial,
    required this.enabled,
    required this.onChanged,
    super.key,
  });
  final String initial;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<_EssayField> createState() => _EssayFieldState();
}

class _EssayFieldState extends State<_EssayField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const Key('assessment-essay'),
    controller: _controller,
    enabled: widget.enabled,
    minLines: 5,
    maxLines: 12,
    maxLength: 10000,
    decoration: const InputDecoration(hintText: 'پاسخ تشریحی خود را بنویسید'),
    onChanged: widget.onChanged,
  );
}
