import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/recording_model.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';
import '../services/background_service.dart';
import '../services/firebase_service.dart';
import '../utils/dialog_utils.dart';
import '../utils/formatters.dart';
import '../utils/logout.dart';
import '../widgets/pulsing_mic_button.dart';
import '../widgets/bouncing_bars_wave.dart';

class RecorderScreenUi extends StatefulWidget {
  final Function(bool)? onThemeChanged;

  RecorderScreenUi({
    super.key,
    this.photoUrl,
    this.displayName,
    this.email,
    this.onThemeChanged,
  });
  String? photoUrl;
  String? displayName;
  String? email;

  @override
  RecorderScreenState createState() => RecorderScreenState();
}

class RecorderScreenState extends State<RecorderScreenUi> with WidgetsBindingObserver {
// Selection state
  bool isSelectionMode = false;
  Set<String> selectedRecordings = <String>{};

  String? _currentPlayingId;

  bool isLoading = false;

  bool isRecording = false;
  bool isPlaying = false;
  bool isPaused = false;
  bool isPermissionGranted = false;
  bool isBackgroundServiceRunning = false;

  FlutterSoundRecorder? _recorder;
  FlutterSoundPlayer? _player;

  StreamSubscription<RecordingDisposition>? _recordingSubscription;
  StreamSubscription<PlaybackDisposition>? _playbackSubscription;

  String? _currentRecordingPath;
  String? _currentPlayingPath;

  List<Recording> _allRecordings = [];

  Duration _recordingDuration = Duration.zero;
  Duration _playbackPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  FlutterLocalNotificationsPlugin? _notificationsPlugin;
  final FlutterBackgroundService _backgroundService = FlutterBackgroundService();

  String? get _currentUserEmail => FirebaseService.currentUser?.email;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DialogUtils.showLoadingDialog(context, 'Initializing Recorder...');
      _onInit().then((_) {
        if (mounted) {
          Navigator.pop(context);
        }
      }).catchError((e) {
        if (mounted) {
          Navigator.pop(context);
          _showMessage('Initialization error: $e');
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.onPrimary,
      appBar: getAppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 15),
          child: isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    color: colorScheme.primary,
                  ),
                )
              : getBody(context),
        ),
      ),
    );
  }

  Widget getBody(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        // Recordings list as the background
        getRecordingsList(),
        // FAB overlay
        Padding(
          padding: const EdgeInsets.all(35),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isPermissionGranted)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colorScheme.outline.withOpacity(0.2)),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.outline.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.warning_rounded, size: 50, color: colorScheme.secondary),
                      const SizedBox(height: 12),
                      Text(
                        'Permissions Required',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                          fontFamily: 'Urbanist',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Microphone access is needed to record audio',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurfaceVariant.withOpacity(0.8),
                          fontFamily: 'Urbanist',
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _requestPermissions,
                        style: FilledButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Grant Permissions',
                          style: TextStyle(
                            fontFamily: 'Urbanist',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              // Updated FAB section
              if (isPermissionGranted && !isSelectionMode)
                SizedBox(
                  width: 70,
                  height: 70,
                  child: FloatingActionButton(
                    onPressed: () async {
                      await _toggleRecording();
                      if (isRecording) _showRecordingBottomSheet(context);
                    },
                    shape: const CircleBorder(),
                    backgroundColor: isRecording ? colorScheme.error : colorScheme.error,
                    child: Icon(
                      isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                      size: 35,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showRecordingBottomSheet(BuildContext context, {bool startRecording = false}) {
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: colorScheme.onPrimary.withOpacity(0.2),
      isDismissible: true, // Allow dismissal by tapping outside
      enableDrag: true, // Enable drag to dismiss
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height: 280, // Slightly increased height
              decoration: BoxDecoration(
                color: colorScheme.onPrimary.withOpacity(0.95),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(), // Disable scrolling
                child: Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Handle bar
                      Container(
                        width: isRecording ? 20 : 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isRecording ? colorScheme.error.withOpacity(0.3) : colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Warning text during recording
                      if (isRecording) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          margin: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorScheme.error.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_rounded,
                                color: colorScheme.error,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Recording in progress - use button below to stop',
                                  style: TextStyle(
                                    color: colorScheme.error,
                                    fontSize: 12,
                                    fontFamily: 'Urbanist',
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Wave animation
                      SizedBox(
                        height: 30,
                        child: BouncingBarsWave(
                          key: ValueKey('wave_$isRecording'),
                          color: colorScheme.primary,
                          height: 25,
                          barCount: 7,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Duration display
                      StreamBuilder<RecordingDisposition>(
                        stream: _recorder!.onProgress,
                        builder: (context, snapshot) {
                          final currentDuration = snapshot.data?.duration ?? _recordingDuration;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.fiber_manual_record, color: colorScheme.primary, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                Formatters.formatDuration(currentDuration),
                                style: TextStyle(
                                  fontSize: 24, // Larger font for better visibility
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onPrimaryContainer,
                                  fontFamily: 'Urbanist',
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Stop button
                      PulsingMicButtonFilled(
                        key: ValueKey('mic_button_$isRecording'),
                        isRecording: isRecording,
                        onPressed: () async {
                          await _toggleRecording();
                          setModalState(() {});
                          if (!isRecording && mounted && Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                        size: 50, // Larger button
                        iconSize: 30,
                        iconColor: Colors.white,
                        pulseColor: colorScheme.error,
                      ),

                      const SizedBox(height: 12),

                      // Stop text instruction
                      Text(
                        'Tap to stop recording',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 14,
                          fontFamily: 'Urbanist',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleRecording() async {
    print('Navigator history before toggle: ${Navigator.of(context).widget.pages}');
    if (!isPermissionGranted) {
      await _requestPermissions();
      return;
    }
    if (_currentUserEmail == null) {
      _showMessage('User not authenticated!');
      return;
    }
    try {
      if (isRecording) {
        // STOPPING RECORDING
        await _cancelRecordingNotification(); // Cancel notification first

        final finalDuration = _recordingDuration.inMilliseconds;
        final recordingPath = _currentRecordingPath;
        await _recorder!.stopRecorder();
        _recordingSubscription?.cancel();
        _recordingSubscription = null;
        await _stopBackgroundService();
        setState(() {
          isRecording = false;
          _recordingDuration = Duration.zero;
          _currentRecordingPath = null;
          isPlaying = false;
          isPaused = false;
        });
        await Future.delayed(const Duration(milliseconds: 100));
        if (mounted && Navigator.canPop(context)) {
          print('Popping bottom sheet');
          Navigator.pop(context);
        } else {
          print('Cannot pop: Navigator history is empty or context is invalid');
        }
        if (mounted) {
          _showNamingBottomSheet(
            context,
            (String recordingName) async {
              DialogUtils.showLoadingDialog(context, 'Processing recording...');
              try {
                if (recordingPath != null) {
                  final recordingId = await _saveRecordingToDatabase(finalDuration, recordingName, recordingPath);
                  if (recordingId != null) {
                    await AudioService().processAndUploadToDrive(recordingId, context);
                  }
                }
                await _loadExistingRecordings();
                if (mounted && Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              } catch (e) {
                if (mounted) {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                  _showMessage('Error processing recording: $e');
                }
              }
            },
            () async {
              await _handleRecordingCancel(recordingPath);
            },
          );
        }
      } else {
        // STARTING RECORDING
        _currentRecordingPath = await _getRecordingPath();

        // Ensure subscription duration is set (must be before listener and startRecorder)
        await _recorder!.setSubscriptionDuration(const Duration(milliseconds: 100));

        _recordingSubscription?.cancel(); // Cancel any previous
        _recordingSubscription = _recorder!.onProgress!.listen((event) {
          print('Progress event: ${event.duration}'); // Debug: Check console for updates
          if (mounted) {
            setState(() {
              _recordingDuration = event.duration;
            });
            // Update notification with current duration
            _updateRecordingNotification();
          }
        });

        await _recorder!.startRecorder(
          toFile: _currentRecordingPath,
          codec: Codec.aacADTS,
        );
        await _recorder!.setSubscriptionDuration(const Duration(milliseconds: 500));
        await _startBackgroundRecording(_currentRecordingPath!);

        setState(() {
          isRecording = true;
          isPlaying = false;
          _recordingDuration = Duration.zero;
        });

        // Show persistent notification
        await _showRecordingNotification();
      }
    } catch (e) {
      print('Recording error: $e');
      _showMessage('Recording error: $e');
      await _cancelRecordingNotification(); // Clean up notification on error
      if (mounted) {
        setState(() {
          isRecording = false;
          _recordingDuration = Duration.zero;
          _currentRecordingPath = null;
          _recordingSubscription = null;
          isPlaying = false;
          isPaused = false;
        });
      }
    }
    print('Navigator history after toggle: ${Navigator.of(context).widget.pages}');
  }

  Future<void> _handleRecordingCancel(String? recordingPath) async {
    if (recordingPath != null) {
      try {
        final file = File(recordingPath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        _showMessage('Error deleting canceled recording: $e');
      }
    }
    if (mounted) {
      setState(() {
        isRecording = false;
        _currentRecordingPath = null;
        _recordingDuration = Duration.zero;
      });
    }
  }

// The rest of the methods remain unchanged
  AppBar getAppBar() {
    final colorScheme = Theme.of(context).colorScheme;

    if (isSelectionMode) {
      return AppBar(
        title: Text(
          '${selectedRecordings.length} selected',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
            fontFamily: 'Urbanist',
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: colorScheme.onSurface),
          onPressed: _exitSelectionMode,
        ),
        backgroundColor: colorScheme.onPrimary,
        actions: [
          TextButton(
            onPressed: selectedRecordings.length == _allRecordings.length ? null : _selectAll,
            child: Text(
              'Select All',
              style: TextStyle(
                color: colorScheme.primary,
                fontFamily: 'Urbanist',
              ),
            ),
          ),
          if (selectedRecordings.length == 1)
            IconButton(
              icon: Icon(Icons.mode_edit_outline_rounded, color: colorScheme.primary),
              onPressed: () => _renameSelectedRecording(),
            ),
          IconButton(
            icon: Icon(Icons.delete_rounded, color: colorScheme.error),
            onPressed: () => _deleteSelectedRecordings(),
          ),
        ],
      );
    }

    return AppBar(
      title: Text(
        'Recordings',
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: colorScheme.primary,
          fontFamily: 'Urbanist',
        ),
      ),
      automaticallyImplyLeading: false,
      backgroundColor: colorScheme.onPrimary,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 4,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: SizedBox(height: 10),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 15),
          child: getProfileImage(),
        ),
      ],
    );
  }

  Widget getProfileImage() {
    final colorScheme = Theme.of(context).colorScheme;

    if (widget.photoUrl != null && widget.photoUrl != '') {
      return GestureDetector(
        onTap: () => _showUserInfoDialog(),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: colorScheme.onPrimaryContainer,
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: 18,
            backgroundImage: NetworkImage(widget.photoUrl!),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => _showUserInfoDialog(),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colorScheme.primaryContainer,
          border: Border.all(
            color: colorScheme.primary.withOpacity(0.3),
            width: 2,
          ),
        ),
        child: CircleAvatar(
          radius: 25,
          backgroundColor: Colors.transparent,
          child: Icon(
            Icons.person_outline_rounded,
            size: 30,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }

  void _toggleTheme(bool isDark) {
    if (widget.onThemeChanged != null) {
      widget.onThemeChanged!(isDark);
    }
  }

  void _showUserInfoDialog() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Center(
            child: Text(
              'User Info',
              style: TextStyle(
                color: colorScheme.primary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFamily: 'Urbanist',
              ),
            ),
          ),
          content: Container(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                widget.photoUrl != null && widget.photoUrl!.isNotEmpty
                    ? Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colorScheme.onPrimaryContainer,
                            width: 3,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 40,
                          backgroundImage: NetworkImage(widget.photoUrl!),
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colorScheme.primaryContainer,
                          border: Border.all(
                            color: colorScheme.primary.withOpacity(0.3),
                            width: 3,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.transparent,
                          child: Icon(
                            Icons.person_outline_rounded,
                            size: 40,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                const SizedBox(height: 20),
                Text(
                  widget.displayName ?? 'User',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                    fontFamily: 'Urbanist',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.email ?? 'No email',
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurfaceVariant,
                    fontFamily: 'Urbanist',
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    Logout.handleLogout(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.secondary,
                    foregroundColor: colorScheme.onSecondary,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 2,
                  ),
                  child: const Text(
                    "Sign out",
                    style: TextStyle(
                      fontFamily: 'Urbanist',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _renameSelectedRecording() {
    if (selectedRecordings.length == 1) {
      final recordingId = selectedRecordings.first;
      final recording = _allRecordings.firstWhere((r) => r.recordingId == recordingId);
      final index = _allRecordings.indexOf(recording);
      _renameRecording(recordingId, context, recording, index);
      _exitSelectionMode();
    }
  }

  void _deleteSelectedRecordings() async {
    final colorScheme = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Delete ${selectedRecordings.length} Recording${selectedRecordings.length > 1 ? 's' : ''}?',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'This action cannot be undone.',
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontFamily: 'Urbanist',
            ),
          ),
          actions: [
            TextButton(
              child: Text('Cancel', style: TextStyle(color: colorScheme.onSurfaceVariant, fontFamily: 'Urbanist')),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            TextButton(
              child: Text(
                'Delete',
                style: TextStyle(color: colorScheme.error, fontFamily: 'Urbanist', fontWeight: FontWeight.w600),
              ),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final recordingsToDelete = _allRecordings.where((r) => selectedRecordings.contains(r.recordingId)).toList();

      _exitSelectionMode();

      for (final recording in recordingsToDelete) {
        await _deleteSpecificRecording(recording);
      }
    }
  }

  Widget getRecordingsList() {
    final colorScheme = Theme.of(context).colorScheme;

    if (_allRecordings.isEmpty) {
      return Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outline.withOpacity(0.1)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mic_off_rounded, size: 60, color: colorScheme.onSurfaceVariant.withOpacity(0.6)),
            const SizedBox(height: 16),
            Text(
              'No recordings yet',
              style: TextStyle(
                fontSize: 18,
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontFamily: 'Urbanist',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the Record button to create your first recording!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                fontFamily: 'Urbanist',
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      // margin: const EdgeInsets.all(20),
      // padding: const EdgeInsets.all(30),
      padding: const EdgeInsets.only(bottom: 20),

      decoration: BoxDecoration(
        color: colorScheme.onPrimary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Expanded(
            child: getMyRecordingsList(),
          ),
        ],
      ),
    );
  }

  Widget getMyRecordingsList() {
    final colorScheme = Theme.of(context).colorScheme;

    if (_allRecordings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mic_off_rounded, size: 60, color: colorScheme.onSurfaceVariant.withOpacity(0.6)),
            const SizedBox(height: 12),
            Text(
              'No recordings yet',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontFamily: 'Urbanist',
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap record to start',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                fontSize: 14,
                fontFamily: 'Urbanist',
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _allRecordings.length,
      itemBuilder: (context, index) {
        final recording = _allRecordings[index];
        final recordingId = recording.recordingId;
        final fileName = recording.fileName;
        final createdAt = recording.createdAt;
        final duration = recording.duration;

        if (fileName == null) {
          return const SizedBox.shrink();
        }

        final isCurrentlyPlayingOrPaused = _currentPlayingId != null && _currentPlayingId == recordingId;
        final isThisPlaying = _currentPlayingId == recordingId;

        return Dismissible(
          key: Key("${recording.recordingId}_${recording.createdAt}"),
          direction: DismissDirection.endToStart,
          background: Container(
            decoration: BoxDecoration(
              color: colorScheme.error,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Icon(
              Icons.delete_outline_outlined,
              color: colorScheme.onError,
              size: 24,
            ),
          ),
          confirmDismiss: (direction) async {
            return await _showDeleteConfirmDialog();
          },
          onDismissed: (direction) {
            setState(() {
              _allRecordings.removeWhere((r) => r.recordingId == recording.recordingId);
            });
            _deleteSpecificRecording(recording);
          },
          child: getRecordingTile(isCurrentlyPlayingOrPaused, fileName, recordingId, isThisPlaying, createdAt, duration,
              recording, context, index),
        );
      },
    );
  }

  Future<bool?> _showDeleteConfirmDialog() async {
    final colorScheme = Theme.of(context).colorScheme;

    return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Delete Recording?',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'This action cannot be undone. Are you sure you want to delete this recording?',
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontFamily: 'Urbanist',
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontFamily: 'Urbanist',
                ),
              ),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            TextButton(
              child: Text(
                'Delete',
                style: TextStyle(
                  color: colorScheme.error,
                  fontFamily: 'Urbanist',
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      },
    );
  }

  Widget getRecordingTile(bool isCurrentlyPlayingOrPaused, String fileName, String? recordingId, bool isThisPlaying,
      String? createdAt, int? duration, Recording recording, BuildContext context, int index) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = selectedRecordings.contains(recordingId);

    return Container(
      decoration: BoxDecoration(
        color: isSelected
            ? colorScheme.primaryContainer.withOpacity(0.3)
            : isCurrentlyPlayingOrPaused
                ? colorScheme.secondaryContainer.withOpacity(0.5)
                : Colors.transparent,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        leading: isSelectionMode
            ? Checkbox(
                value: isSelected,
                onChanged: (bool? value) {
                  _toggleSelectionMode(recordingId!);
                },
                activeColor: colorScheme.primary,
                shape: const CircleBorder(),
              )
            : null,
        title: Text(
          path.basenameWithoutExtension(fileName),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            fontFamily: 'Urbanist',
            color: colorScheme.scrim,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: isThisPlaying && isPlaying ? _buildDurationSlider() : unknownDateDuration(createdAt!, duration),
        trailing: isSelectionMode
            ? null
            : Container(
                width: 48,
                height: 48,
                // decoration: BoxDecoration(
                //   shape: BoxShape.circle,
                //   color: isCurrentlyPlayingOrPaused
                //       ? colorScheme.secondary.withOpacity(0.1)
                //       : colorScheme.primaryContainer.withOpacity(0.3),
                // ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isPlaying && isCurrentlyPlayingOrPaused ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 30,
                    color: isCurrentlyPlayingOrPaused ? colorScheme.secondary : colorScheme.primary,
                  ),
                  onPressed: () {
                    _playSpecificRecording(recording);
                  },
                ),
              ),
        onTap: () {
          if (isSelectionMode) {
            _toggleSelectionMode(recordingId!);
          }
          // _playSpecificRecording(recording);
        },
        onLongPress: () {
          _toggleSelectionMode(recordingId!);
        },
      ),
    );
  }

  Widget unknownDateDuration(String? createdAt, int? duration) {
    final colorScheme = Theme.of(context).colorScheme;

    DateTime utcDate = DateTime.parse(createdAt!);
    DateTime localDate = utcDate.toLocal();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Formatters.formatDateTime(localDate),
          style: TextStyle(
            fontSize: 12,
            color: colorScheme.onSurfaceVariant.withOpacity(0.8),
            fontFamily: 'Urbanist',
          ),
        ),
        const SizedBox(height: 2),
        Text(
          duration != null ? Formatters.formatDuration(Duration(milliseconds: duration)) : 'Unknown duration',
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
            fontFamily: 'Urbanist',
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildDurationSlider() {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              Formatters.formatDuration(_playbackPosition),
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSecondaryContainer,
                fontWeight: FontWeight.w500,
                fontFamily: 'Urbanist',
              ),
            ),
            Text(
              Formatters.formatDuration(_totalDuration),
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSecondaryContainer,
                fontWeight: FontWeight.w500,
                fontFamily: 'Urbanist',
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: colorScheme.secondary,
            inactiveTrackColor: colorScheme.outline.withOpacity(0.3),
            thumbColor: colorScheme.secondary,
            overlayColor: colorScheme.secondary.withOpacity(0.12),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            trackHeight: 3,
          ),
          child: Slider(
            value: _totalDuration.inMilliseconds > 0
                ? (_playbackPosition.inMilliseconds / _totalDuration.inMilliseconds).clamp(0.0, 1.0)
                : 0.0,
            onChanged: (value) {
              if (_totalDuration.inMilliseconds > 0) {
                final newPosition = Duration(milliseconds: (_totalDuration.inMilliseconds * value).round());
                setState(() {
                  _playbackPosition = newPosition;
                });
              }
            },
            onChangeEnd: _seekToPosition,
          ),
        ),
      ],
    );
  }

  void _toggleSelectionMode(String recordingId) {
    setState(() {
      if (!isSelectionMode) {
        isSelectionMode = true;
        selectedRecordings.add(recordingId);
      } else {
        if (selectedRecordings.contains(recordingId)) {
          selectedRecordings.remove(recordingId);
          if (selectedRecordings.isEmpty) {
            isSelectionMode = false;
          }
        } else {
          selectedRecordings.add(recordingId);
        }
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      isSelectionMode = false;
      selectedRecordings.clear();
    });
  }

  void _selectAll() {
    setState(() {
      selectedRecordings = _allRecordings.where((r) => r.recordingId != null).map((r) => r.recordingId!).toSet();
    });
  }

  Future<void> _renameRecording(String recordingId, BuildContext context, Recording recording, int index) async {
    final colorScheme = Theme.of(context).colorScheme;
    final TextEditingController nameController =
        TextEditingController(text: path.basenameWithoutExtension(recording.fileName!));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.onPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Rename Recording',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                  fontFamily: 'Urbanist',
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontFamily: 'Urbanist',
                ),
                decoration: InputDecoration(
                  labelText: 'Recording Name',
                  labelStyle: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontFamily: 'Urbanist',
                  ),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: colorScheme.outline),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: colorScheme.primary, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest,
                ),
                autofocus: true,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontFamily: 'Urbanist',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      String newName = nameController.text.trim();

                      if (newName.isNotEmpty && !newName.endsWith('.aac')) {
                        newName = '$newName.aac';
                      }

                      String currentFileName = recording.fileName!;

                      if (newName.isNotEmpty && newName != currentFileName) {
                        try {
                          final tempDir = await getTemporaryDirectory();
                          final oldLocalFile = File('${tempDir.path}/$currentFileName ');
                          final newLocalFile = File('${tempDir.path}/$newName');

                          if (await oldLocalFile.exists()) {
                            await oldLocalFile.rename(newLocalFile.path);
                          }

                          await ApiService.updateRecordingFileName(recordingId, newName);

                          setState(() {
                            final updatedRecording = Recording()
                              ..recordingId = recordingId
                              ..fileName = newName
                              ..audioData = null
                              ..duration = recording.duration
                              ..createdAt = recording.createdAt
                              ..fileSize = recording.fileSize;

                            _allRecordings[index] = updatedRecording;
                          });

                          if (_currentPlayingId == recordingId) {
                            _currentPlayingId = newName;
                            if (await newLocalFile.exists()) {
                              _currentPlayingPath = newLocalFile.path;
                            }
                          }

                          Navigator.pop(context);
                        } catch (e) {
                          _showMessage('Error: The server took too long to respond.');
                          try {
                            final tempDir = await getTemporaryDirectory();
                            final oldLocalFile = File('${tempDir.path}/$currentFileName');
                            final newLocalFile = File('${tempDir.path}/$newName');

                            if (await newLocalFile.exists() && !await oldLocalFile.exists()) {
                              await newLocalFile.rename(oldLocalFile.path);
                            }
                          } catch (cleanupError) {}
                          _showMessage('Error renaming recording: $e');
                          Navigator.pop(context);
                        }
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        fontFamily: 'Urbanist',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: colorScheme.onInverseSurface,
            fontFamily: 'Urbanist',
          ),
        ),
        backgroundColor: colorScheme.inverseSurface,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _showNamingBottomSheet(BuildContext context, Function(String) onNameConfirmed, VoidCallback onCancel) {
    final colorScheme = Theme.of(context).colorScheme;
    final TextEditingController nameController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.onPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Save Recording',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                  fontFamily: 'Urbanist',
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontFamily: 'Urbanist',
                ),
                decoration: InputDecoration(
                  labelText: 'Recording Name',
                  hintText: 'Enter a name for your recording',
                  labelStyle: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontFamily: 'Urbanist',
                  ),
                  hintStyle: TextStyle(
                    color: colorScheme.onSurfaceVariant.withOpacity(0.6),
                    fontFamily: 'Urbanist',
                  ),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(color: colorScheme.outline),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: colorScheme.primary, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest,
                ),
                autofocus: true,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      onCancel();
                      Navigator.pop(context);
                    },
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontFamily: 'Urbanist',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final finalName = name.isNotEmpty ? name : 'recording_${DateTime.now().millisecondsSinceEpoch}';
                      Navigator.pop(context);
                      await onNameConfirmed(finalName);
                    },
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        fontFamily: 'Urbanist',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteAllRecordings() async {
    if (_currentUserEmail == null) return;
    final colorScheme = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Delete All Recordings?',
            style: TextStyle(
              color: colorScheme.onSurface,
              fontFamily: 'Urbanist',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'This action cannot be undone. Are you sure you want to delete all ${_allRecordings.length} recordings?',
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontFamily: 'Urbanist',
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontFamily: 'Urbanist',
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text(
                'Delete All',
                style: TextStyle(
                  color: colorScheme.error,
                  fontFamily: 'Urbanist',
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () async {
                Navigator.of(context).pop();
                await _performDeleteAll();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _playSpecificRecording(Recording recording) async {
    try {
      if (recording.recordingId == null) {
        throw Exception('Recording recordingId is null');
      }

      String? playPath;

      final tempDir = await getTemporaryDirectory();
      final localFile = File('${tempDir.path}/${recording.recordingId}_processed.aac');

      if (await localFile.exists()) {
        playPath = localFile.path;
      } else {
        String? base64Audio = recording.processedAudio ?? recording.audioData;

        if (base64Audio != null && base64Audio.isNotEmpty) {
          playPath = await _createTempFileFromBase64MongoDB(base64Audio, localFile.path);
        } else {
          final fetchedRecording = await ApiService.getRecordingByEmailAndRecordingId(recording.recordingId!);

          if (fetchedRecording != null && (fetchedRecording.processedAudio?.isNotEmpty ?? false)) {
            playPath = await _createTempFileFromBase64MongoDB(fetchedRecording.processedAudio!, localFile.path);
          } else if (fetchedRecording != null && (fetchedRecording.audioData?.isNotEmpty ?? false)) {
            playPath = await _createTempFileFromBase64MongoDB(fetchedRecording.audioData!, localFile.path);
          } else {
            throw Exception('Failed to fetch processed audio from server');
          }
        }
      }

      if (isPlaying && _currentPlayingPath == playPath) {
        await _player!.pausePlayer();
        setState(() {
          isPlaying = false;
          isPaused = true;
        });
        return;
      }

      if (isPaused && _currentPlayingPath == playPath) {
        await _player!.resumePlayer();
        setState(() {
          isPlaying = true;
          isPaused = false;
        });
        return;
      }

      if (isPlaying || isPaused) {
        await _player!.stopPlayer();
        _playbackSubscription?.cancel();
      }

      _playbackSubscription = _player!.onProgress!.listen((event) {
        if (mounted) {
          setState(() {
            _playbackPosition = event.position;
            _totalDuration = event.duration;
          });
        }
      });

      await _player!.startPlayer(
        fromURI: playPath,
        codec: Codec.aacADTS,
        whenFinished: () {
          _playbackSubscription?.cancel();
          if (mounted) {
            setState(() {
              isPlaying = false;
              isPaused = false;
              _playbackPosition = Duration.zero;
              _totalDuration = Duration.zero;
              _currentPlayingPath = null;
              _currentPlayingId = null;
            });
          }
        },
      );

      await _player!.setSubscriptionDuration(const Duration(milliseconds: 100));

      setState(() {
        isPlaying = true;
        isPaused = false;
        _currentPlayingPath = playPath;
        _currentPlayingId = recording.recordingId;
      });
    } catch (e) {
      _showMessage('Error playing processed recording: $e');
    }
  }

  Future<String> _createTempFileFromBase64MongoDB(String base64Data, String filePath) async {
    final bytes = base64Decode(base64Data);
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> _deleteSpecificRecording(Recording recording) async {
    if (_currentUserEmail == null) return;

    try {
      await ApiService.deleteRecording(recording.recordingId!);

      final tempDir = await getTemporaryDirectory();
      final localFile = File('${tempDir.path}/${recording.recordingId}');
      if (await localFile.exists()) {
        await localFile.delete();
      }

      if (_currentPlayingId != null && _currentPlayingId == recording.recordingId) {
        await _player!.stopPlayer();
        _playbackSubscription?.cancel();
        setState(() {
          isPlaying = false;
          isPaused = false;
          _currentPlayingPath = null;
          _currentPlayingId = null;
          _playbackPosition = Duration.zero;
          _totalDuration = Duration.zero;
        });
      }

      await _loadExistingRecordings();
    } catch (e) {
      _showMessage('Error deleting recording: $e');
    }
  }

  Future<String?> _saveRecordingToDatabase(int duration, String fileName, String recordingPath) async {
    if (recordingPath == null || _currentUserEmail == null) return null;

    try {
      final audioFile = File(recordingPath);

      if (!await audioFile.exists()) {
        _showMessage('Recording file not found!');
        return null;
      }

      final fileSize = await audioFile.length();
      if (fileSize > 10 * 1024 * 1024) {
        _showMessage('Recording too large for cloud storage (${Formatters.formatFileSize(fileSize)})');
        return null;
      }

      final audioBytes = await audioFile.readAsBytes();
      final audioData = base64Encode(audioBytes);

      if (!fileName.endsWith('.aac')) {
        fileName = '$fileName.aac';
      }

      final recording = Recording()
        ..fileName = fileName
        ..audioData = audioData
        ..duration = duration
        ..fileSize = fileSize;

      final savedRecording = await ApiService.addRecording(recording);

      print('Recording saved successfully with ID: ${savedRecording.recordingId}');

      return savedRecording.recordingId;
    } catch (e) {
      _showMessage('Failed to save to cloud: $e');
      print('Error saving recording to database: $e');
      return null;
    }
  }

  Future<String> _getRecordingPath() async {
    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'recording_${DateTime.now().millisecondsSinceEpoch}.aac';
    return path.join(directory.path, fileName);
  }

  Future<void> _stopBackgroundService() async {
    try {
      _backgroundService.invoke('stopRecording');
      setState(() {
        isBackgroundServiceRunning = false;
      });
    } catch (e) {
      print('Error stopping background service: $e');
    }
  }

  Future<void> _performDeleteAll() async {
    if (_currentUserEmail == null) return;

    try {
      await _stopAll();
      await ApiService.deleteAllUserRecordings();
      await _loadExistingRecordings();
    } catch (e) {
      _showMessage('Error deleting recordings: $e');
    }
  }

  Future<void> _stopAll() async {
    try {
      if (isRecording) {
        await _recorder!.stopRecorder();
        _recordingSubscription?.cancel();
      }
      if (isPlaying) {
        await _player!.stopPlayer();
        _playbackSubscription?.cancel();
      }

      setState(() {
        isRecording = false;
        isPlaying = false;
        isPaused = false;
        _recordingDuration = Duration.zero;
        _playbackPosition = Duration.zero;
        _totalDuration = Duration.zero;
        _currentPlayingPath = null;
      });
    } catch (e) {
      _showMessage('Error stopping: $e');
    }
  }

  Future<void> _seekToPosition(double value) async {
    if (_player != null && _currentPlayingPath != null && _totalDuration.inMilliseconds > 0) {
      try {
        final newPosition = Duration(milliseconds: (_totalDuration.inMilliseconds * value).round());
        await _player!.seekToPlayer(newPosition);
        setState(() {
          _playbackPosition = newPosition;
        });
      } catch (e) {
        print('Seek error: $e');
      }
    }
  }

  Future<void> _onInit() async {
    isLoading = true;
    refresh();
    await _configureAudioSession();
    await _initializeAudio();
    await _initializeNotifications();
    await _initializeBackgroundService();
    isLoading = false;
    refresh();
  }

  void refresh() {
    setState(() {});
  }

  Future<void> _initializeNotifications() async {
    _notificationsPlugin = FlutterLocalNotificationsPlugin();

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'voice_recorder_channel',
      'Voice Recorder Channel',
      description: 'This channel is used for background voice recording notifications.',
      importance: Importance.defaultImportance,
      // icon: 'ic_launcher',
    );

    await _notificationsPlugin
        ?.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icons'); //ic_launcher');
    const DarwinInitializationSettings initializationSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _notificationsPlugin?.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.actionId == 'stop_recording') {
          _stopRecordingFromNotification();
        }
      },
    );

    if (Platform.isAndroid) {
      await Permission.notification.request();
      await Permission.systemAlertWindow.request();
      await Permission.ignoreBatteryOptimizations.request();
    }
  }

  void _stopRecordingFromNotification() async {
    if (isRecording) {
      await _toggleRecording();
    }
  }

  Future<void> _startBackgroundRecording(String recordingPath) async {
    try {
      await _backgroundService.startService();
      _backgroundService.invoke('startRecording', {
        'filePath': recordingPath,
      });

      setState(() {
        isBackgroundServiceRunning = true;
      });
    } catch (e) {
      print('Error starting background service: $e');
      _showMessage('Error starting background recording: $e');
    }
  }

  Future<void> _initializeBackgroundService() async {
    await _backgroundService.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'voice_recorder_channel',
        initialNotificationTitle: 'Voice Recorder',
        initialNotificationContent: 'Ready to record',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  Future<void> _configureAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.defaultToSpeaker,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        avAudioSessionRouteSharingPolicy: AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.speech,
          flags: AndroidAudioFlags.none,
          usage: AndroidAudioUsage.voiceCommunication,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: false,
      ));
    } catch (e) {
      print('Error configuring audio session: $e');
    }
  }

  Future<void> _initializeAudio() async {
    _recorder = FlutterSoundRecorder();
    _player = FlutterSoundPlayer();

    await _requestPermissions();

    if (isPermissionGranted) {
      try {
        await _recorder!.openRecorder();
        // Set subscription duration early for progress updates (100ms for smooth real-time)
        await _recorder!.setSubscriptionDuration(const Duration(milliseconds: 100));

        await _player!.openPlayer();
        await _loadExistingRecordings();
        // Initialize background service after audio is ready
        await _initializeBackgroundService();
      } catch (e) {
        print('Error initializing audio: $e');
        _showMessage('Error initializing audio: $e');
      }
    }
  }

  Future<void> _loadExistingRecordings() async {
    if (_currentUserEmail == null) {
      setState(() {
        _allRecordings = [];
      });
      return;
    }

    try {
      final recordings = await ApiService.getUserRecordings();
      if (mounted) {
        setState(() {
          _allRecordings = recordings;
        });
      }
    } catch (e) {
      print('Error loading recordings: $e');
      if (mounted) {
        _showMessage('Error loading recordings: $e');
      }
    }
  }

  Future<void> _requestPermissions() async {
    Map<Permission, PermissionStatus> permissions = await [
      Permission.microphone,
      Permission.notification,
      if (Platform.isAndroid) ...[
        Permission.systemAlertWindow,
        Permission.ignoreBatteryOptimizations,
      ],
    ].request();

    bool allGranted =
        permissions.values.every((status) => status == PermissionStatus.granted || status == PermissionStatus.limited);

    if (permissions[Permission.microphone] == PermissionStatus.granted) {
      setState(() {
        isPermissionGranted = true;
      });
    }

    if (!isPermissionGranted) {
      _showMessage('Microphone permission is required!');
    }
    if (!allGranted) {
      _showMessage('Some permissions missing. Background recording may not work properly.');
      permissions.forEach((permission, status) {
        if (status != PermissionStatus.granted && status != PermissionStatus.limited) {
          print('Missing permission: $permission, Status: $status');
        }
      });
    }
  }

  // Add this method to show persistent notification during recording
  Future<void> _showRecordingNotification() async {
    if (_notificationsPlugin == null) return;

    const AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'voice_recorder_channel',
      'Voice Recorder Channel',
      channelDescription: 'Recording notifications',
      importance: Importance.high,
      priority: Priority.high,
      ongoing: true, // Makes notification persistent
      autoCancel: false,
      showWhen: false,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'stop_recording',
          'Stop Recording',
          icon: DrawableResourceAndroidBitmap('@drawable/ic_stop'),
          showsUserInterface: true,
        ),
      ],
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);

    await _notificationsPlugin!.show(
      999, // Use a specific ID for recording notification
      'Recording in Progress',
      'Tap to stop recording • ${Formatters.formatDuration(_recordingDuration)}',
      platformChannelSpecifics,
    );
  }

// Update the recording notification with duration
  Future<void> _updateRecordingNotification() async {
    if (_notificationsPlugin == null || !isRecording) return;

    const AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'voice_recorder_channel',
      'Voice Recorder Channel',
      channelDescription: 'Recording notifications',
      importance: Importance.high,
      priority: Priority.high,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'stop_recording',
          'Stop Recording',
          icon: DrawableResourceAndroidBitmap('@drawable/ic_stop'),
          showsUserInterface: true,
        ),
      ],
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);

    await _notificationsPlugin!.show(
      999,
      'Recording in Progress',
      'Tap to stop recording • ${Formatters.formatDuration(_recordingDuration)}',
      platformChannelSpecifics,
    );
  }

// Cancel recording notification
  Future<void> _cancelRecordingNotification() async {
    if (_notificationsPlugin == null) return;
    await _notificationsPlugin!.cancel(999);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordingSubscription?.cancel();
    _playbackSubscription?.cancel();
    _recorder?.closeRecorder();

    // Close recorder (replaces closeAudioSession in v9+)
    if (_recorder != null) {
      _recorder!.closeRecorder();
      _recorder = null;
    }

    _player?.closePlayer();
    _stopBackgroundService();
    super.dispose();
  }
}
