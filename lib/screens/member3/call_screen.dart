import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../services/chat_service.dart';

class CallScreen extends StatefulWidget {
  final String chatId;
  final bool video;
  final String? incomingId;
  const CallScreen({
    super.key,
    required this.chatId,
    required this.video,
    this.incomingId,
  });
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final service = ChatService();
  final local = RTCVideoRenderer(), remote = RTCVideoRenderer();
  RTCPeerConnection? peer;
  MediaStream? media;
  StreamSubscription? callSub, iceSub;
  Timer? timer;
  Future<void>? cleanupFuture;
  late final String uid = service.uid;
  late final collection = service.chats.doc(widget.chatId).collection('calls');
  late final ref = widget.incomingId == null
      ? collection.doc()
      : collection.doc(widget.incomingId);
  final outgoing = <RTCIceCandidate>[];
  final received = <String, RTCIceCandidate>{};
  final added = <String>{};
  bool published = false, remoteReady = false, settingRemote = false;
  bool initialized = false, closed = false, mic = true, camera = true;
  bool draining = false, disposing = false;
  String status = 'Preparing microphone/camera…';

  @override
  void initState() {
    super.initState();
    unawaited(start());
  }

  void showStatus(String value) {
    if (mounted && !disposing) setState(() => status = value);
  }

  Map<String, dynamic> description(RTCSessionDescription d) => {
    'sdp': d.sdp,
    'type': d.type,
  };

  Future<void> start() async {
    try {
      await local.initialize();
      await remote.initialize();
      if (closed) {
        await local.dispose();
        await remote.dispose();
        return;
      }
      if (mounted) setState(() => initialized = true);
      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': widget.video ? {'facingMode': 'user'} : false,
      });
      if (closed) {
        for (final track in stream.getTracks()) {
          await track.stop();
        }
        await stream.dispose();
        return;
      }
      media = stream;
      local.srcObject = stream;
      // STUN for direct connections; a private TURN server can be supplied at build time.
      const turnUrl = String.fromEnvironment('TURN_URL');
      const turnUser = String.fromEnvironment('TURN_USER');
      const turnPassword = String.fromEnvironment('TURN_PASSWORD');
      final connection = await createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
          if (turnUrl.isNotEmpty)
            {'urls': turnUrl, 'username': turnUser, 'credential': turnPassword},
        ],
        'sdpSemantics': 'unified-plan',
      });
      if (closed) {
        await connection.close();
        await connection.dispose();
        return;
      }
      peer = connection;
      connection.onTrack = (event) {
        if (!closed && event.streams.isNotEmpty)
          remote.srcObject = event.streams.first;
      };
      connection.onConnectionState = (state) {
        if (closed) return;
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          timer?.cancel();
          showStatus('Connected');
        } else if (state ==
            RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          showStatus('Connection failed. A TURN relay may be needed.');
        }
      };
      connection.onIceCandidate = (candidate) {
        if (closed ||
            candidate.candidate == null ||
            candidate.candidate!.isEmpty)
          return;
        if (!published) {
          outgoing.add(candidate);
        } else {
          unawaited(sendIce(candidate));
        }
      };
      for (final track in stream.getTracks()) {
        await connection.addTrack(track, stream);
      }
      if (closed) return;

      if (widget.incomingId == null) {
        final offer = await connection.createOffer();
        await connection.setLocalDescription(offer);
        if (closed) return;
        await ref.set({
          'callerId': uid,
          'video': widget.video,
          'status': 'ringing',
          'offer': description(offer),
          'createdAt': FieldValue.serverTimestamp(),
        });
        showStatus('Ringing… Ask the other person to open this chat.');
      } else {
        final data = (await ref.get()).data();
        if (data == null ||
            data['status'] != 'ringing' ||
            data['callerId'] == uid) {
          throw StateError('Call is no longer available.');
        }
        final offer = data['offer'] as Map;
        await connection.setRemoteDescription(
          RTCSessionDescription(offer['sdp'], offer['type']),
        );
        remoteReady = true;
        final answer = await connection.createAnswer();
        await connection.setLocalDescription(answer);
        if (closed) return;
        await service.db.runTransaction((tx) async {
          final current = (await tx.get(ref)).data();
          if (current?['status'] != 'ringing' || current?['callerId'] == uid) {
            throw StateError('Call already answered or ended.');
          }
          tx.update(ref, {'answer': description(answer), 'status': 'accepted'});
        });
        showStatus('Connecting…');
      }
      published = true;
      if (closed) {
        await endRemote();
        return;
      }
      for (final candidate in outgoing) {
        await sendIce(candidate);
      }
      outgoing.clear();
      callSub = ref.snapshots().listen(
        onCall,
        onError: (Object _) => showStatus('Call signaling unavailable.'),
      );
      iceSub = ref
          .collection('ice')
          .snapshots()
          .listen(
            onIce,
            onError: (Object _) =>
                showStatus('Could not exchange network candidates.'),
          );
      timer = Timer(const Duration(seconds: 90), () {
        if (!closed && status != 'Connected') {
          showStatus('Call timed out. End and retry.');
          unawaited(endRemote());
          unawaited(cleanup());
        }
      });
    } catch (_) {
      if (!closed) {
        showStatus(
          'Could not start call. Check permissions, connection and call status.',
        );
        unawaited(endRemote());
        await cleanup();
      }
    }
  }

  Future<void> sendIce(RTCIceCandidate c) async {
    if (closed) return;
    try {
      await ref.collection('ice').add({
        'senderId': uid,
        'candidate': c.candidate,
        'sdpMid': c.sdpMid,
        'sdpMLineIndex': c.sdpMLineIndex,
      });
    } catch (_) {
      if (!closed) showStatus('Could not send network candidate.');
    }
  }

  Future<void> onCall(DocumentSnapshot<Map<String, dynamic>> snapshot) async {
    final data = snapshot.data();
    if (closed || data == null) return;
    if (data['status'] == 'ended') {
      showStatus('Call ended');
      await cleanup();
      return;
    }
    if (data['status'] == 'accepted' && !remoteReady && !settingRemote) {
      settingRemote = true;
      try {
        final answer = data['answer'] as Map;
        await peer!.setRemoteDescription(
          RTCSessionDescription(answer['sdp'], answer['type']),
        );
        remoteReady = true;
        if (status != 'Connected') showStatus('Connecting…');
        await drain();
      } catch (_) {
        showStatus('Could not connect to the other person.');
      } finally {
        settingRemote = false;
      }
    }
  }

  void onIce(QuerySnapshot<Map<String, dynamic>> snapshot) {
    if (closed) return;
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['senderId'] != uid && !added.contains(doc.id)) {
        received[doc.id] = RTCIceCandidate(
          data['candidate'],
          data['sdpMid'],
          data['sdpMLineIndex'],
        );
      }
    }
    unawaited(drain());
  }

  Future<void> drain() async {
    if (closed || !remoteReady || draining) return;
    draining = true;
    try {
      while (received.isNotEmpty && !closed) {
        final id = received.keys.first, candidate = received.remove(id)!;
        if (added.add(id)) await peer!.addCandidate(candidate);
      }
    } catch (_) {
      showStatus('Network candidate failed. Try calling again.');
    } finally {
      draining = false;
    }
  }

  Future<void> endRemote() async {
    if (!published) return;
    try {
      await ref.update({'status': 'ended'}).timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<void> cleanup() => cleanupFuture ??= releaseMedia();

  Future<void> releaseMedia() async {
    if (closed) return;
    closed = true;
    timer?.cancel();
    if (mounted && !disposing) setState(() {});
    await callSub?.cancel();
    await iceSub?.cancel();
    if (initialized) {
      local.srcObject = null;
      remote.srcObject = null;
    }
    for (final track in media?.getTracks() ?? <MediaStreamTrack>[]) {
      await track.stop();
    }
    await media?.dispose();
    await peer?.close();
    await peer?.dispose();
  }

  @override
  void dispose() {
    disposing = true;
    unawaited(endRemote());
    unawaited(
      cleanup().whenComplete(() async {
        if (initialized) {
          await local.dispose();
          await remote.dispose();
        }
      }),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.video ? 'Video call' : 'Voice call')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: initialized && widget.video && !closed
                ? Stack(
                    children: [
                      Positioned.fill(
                        child: RTCVideoView(
                          remote,
                          objectFit:
                              RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        width: 110,
                        height: 150,
                        child: RTCVideoView(local, mirror: true),
                      ),
                    ],
                  )
                : Center(
                    child: Icon(
                      widget.video ? Icons.videocam : Icons.call,
                      size: 80,
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(status, textAlign: TextAlign.center),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Mute microphone',
                icon: Icon(mic ? Icons.mic : Icons.mic_off),
                onPressed: closed || media == null
                    ? null
                    : () => setState(() {
                        mic = !mic;
                        for (final track in media!.getAudioTracks()) {
                          track.enabled = mic;
                        }
                      }),
              ),
              if (widget.video)
                IconButton(
                  tooltip: 'Toggle camera',
                  icon: Icon(camera ? Icons.videocam : Icons.videocam_off),
                  onPressed: closed || media == null
                      ? null
                      : () => setState(() {
                          camera = !camera;
                          for (final track in media!.getVideoTracks()) {
                            track.enabled = camera;
                          }
                        }),
                ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.call_end),
                label: const Text('End'),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}
