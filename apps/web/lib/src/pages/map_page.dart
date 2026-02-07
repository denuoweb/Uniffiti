import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uniffiti_ui_primitives/ui_primitives.dart';

import '../config/app_env.dart';
import '../services/maintenance_service.dart';
import '../services/map_service.dart';
import '../services/university_service.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key, required this.universityId});

  final String universityId;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final UniversityService _universityService = UniversityService();
  final MapService _mapService = MapService();
  final MaintenanceService _maintenanceService = MaintenanceService();

  String? _selectedArtistId;
  bool _includeRemoved = false;
  bool _pendingLinkChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attemptPendingMaintenanceLinkCompletion();
    });
  }

  Future<void> _attemptPendingMaintenanceLinkCompletion() async {
    if (_pendingLinkChecked) {
      return;
    }
    _pendingLinkChecked = true;

    final result = await _maintenanceService.completePendingEmailLinkIfPresent(
      activeUniversityId: widget.universityId,
    );

    if (!mounted || result.status == PendingLinkCompletionStatus.noLinkDetected) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _universityService.getUniversity(widget.universityId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Map')),
            body: Center(child: Text('Failed to load university: ${snapshot.error}')),
          );
        }

        final university = snapshot.data!;

        return StreamBuilder<List<ArtistView>>(
          stream: _mapService.streamArtists(widget.universityId),
          builder: (context, artistSnapshot) {
            final artists = artistSnapshot.data ?? const <ArtistView>[];
            return StreamBuilder<List<MarkView>>(
              stream: _mapService.streamMarks(
                universityId: widget.universityId,
                artistId: _selectedArtistId,
                includeRemoved: _includeRemoved,
              ),
              builder: (context, markSnapshot) {
                final marks = markSnapshot.data ?? const <MarkView>[];
                return StreamBuilder<MaintenanceState>(
                  stream: _maintenanceService.watchMaintenanceState(widget.universityId),
                  builder: (context, maintenanceSnapshot) {
                    final maintenance = maintenanceSnapshot.data ??
                        const MaintenanceState(
                          signedIn: false,
                          canManage: false,
                          reason: 'Not signed in',
                        );

                    final markers = marks
                        .map((mark) => Marker(
                              markerId: MarkerId(mark.markId),
                              position: LatLng(mark.lat, mark.lng),
                              icon: BitmapDescriptor.defaultMarkerWithHue(
                                _hueForArtist(mark.artistId, artists),
                              ),
                              onTap: () => _showMarkDetails(
                                context,
                                mark,
                                artists,
                                maintenance,
                              ),
                            ))
                        .toSet();

                    return Scaffold(
                      appBar: AppBar(
                        title: Text('${university.displayName} Map'),
                        actions: [
                          SizedBox(
                            width: 220,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                              child: AppSelect<String?>(
                                value: _selectedArtistId,
                                items: [null, ...artists.map((a) => a.artistId)],
                                onChanged: (value) {
                                  setState(() {
                                    _selectedArtistId = value;
                                  });
                                },
                                labelBuilder: (item) {
                                  if (item == null) {
                                    return 'All Artists';
                                  }
                                  return artists.firstWhere((a) => a.artistId == item).name;
                                },
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _showReportDialog(context),
                            child: const Text('Report', style: TextStyle(color: Colors.white)),
                          ),
                          TextButton(
                            onPressed: () async {
                              await _showMaintenanceDialog(context, maintenance);
                            },
                            child: const Text('Maintenance', style: TextStyle(color: Colors.white)),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                      body: Column(
                        children: [
                          if (maintenance.signedIn)
                            SwitchListTile(
                              value: _includeRemoved,
                              onChanged: maintenance.canManage
                                  ? (value) => setState(() {
                                        _includeRemoved = value;
                                      })
                                  : null,
                              title: const Text('Include removed marks'),
                              subtitle: Text(maintenance.reason),
                            ),
                          Expanded(
                            child: GoogleMap(
                              initialCameraPosition: CameraPosition(
                                target: LatLng(university.mapCenterLat, university.mapCenterLng),
                                zoom: university.mapDefaultZoom,
                              ),
                              markers: markers,
                              myLocationEnabled: false,
                              mapToolbarEnabled: true,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  double _hueForArtist(String artistId, List<ArtistView> artists) {
    ArtistView? artist;
    for (final candidate in artists) {
      if (candidate.artistId == artistId) {
        artist = candidate;
        break;
      }
    }
    final token = artist?.colorToken ?? 'hsl(200,70%,45%)';
    final match = RegExp(r'hsl\((\d+)').firstMatch(token);
    if (match == null) {
      return BitmapDescriptor.hueAzure;
    }
    return double.tryParse(match.group(1) ?? '') ?? BitmapDescriptor.hueAzure;
  }

  Future<void> _showMarkDetails(
    BuildContext context,
    MarkView mark,
    List<ArtistView> artists,
    MaintenanceState maintenance,
  ) async {
    final photoUrl = await _mapService.resolvePhotoUrl(mark.primaryPhotoRef);
    if (!context.mounted) {
      return;
    }

    ArtistView? artist;
    for (final candidate in artists) {
      if (candidate.artistId == mark.artistId) {
        artist = candidate;
        break;
      }
    }
    final artistName = artist?.name ?? 'Unknown Artist';

    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(artistName, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text('Coordinates: ${mark.lat.toStringAsFixed(6)}, ${mark.lng.toStringAsFixed(6)}'),
              Text('Last seen: ${mark.lastSeenAt?.toIso8601String() ?? '--'}'),
              const SizedBox(height: 8),
              if (photoUrl != null)
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Image.network(photoUrl, fit: BoxFit.cover),
                )
              else
                Text('Photo reference: ${mark.primaryPhotoRef}'),
              const SizedBox(height: 12),
              if (maintenance.canManage)
                Row(
                  children: [
                    AppButton(
                      label: mark.status == 'active' ? 'Mark Removed' : 'Restore',
                      onPressed: () async {
                        await _maintenanceService.setMarkStatus(
                          markId: mark.markId,
                          targetStatus: mark.status == 'active' ? 'removed' : 'active',
                        );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ],
                )
              else
                Text('Maintenance disabled: ${maintenance.reason}'),
            ],
          ),
        );
      },
    );
  }

  void _showReportDialog(BuildContext context) {
    const mobileLink = AppEnv.mobileAppLink;

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Report from Mobile App'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Submissions are mobile-only. Scan this QR code to open/install the app.'),
              const SizedBox(height: 12),
              QrImageView(data: mobileLink, size: 180),
              const SizedBox(height: 8),
              SelectableText(mobileLink),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showMaintenanceDialog(BuildContext context, MaintenanceState state) async {
    final pendingEmail = await _maintenanceService.getPendingEmail();
    if (!context.mounted) {
      return;
    }

    final emailController = TextEditingController(text: pendingEmail ?? '');
    List<TenantOption> ambiguousOptions = const [];
    String? selectedUniversityId;
    String? infoMessage;
    String? errorMessage;
    bool loading = false;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Maintenance Access'),
              content: SizedBox(
                width: 440,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.signedIn) ...[
                      Text('Signed in as ${_maintenanceService.currentUser?.email ?? '--'}'),
                      Text('Status: ${state.reason}'),
                    ] else ...[
                      const Text('Sign in with school email to manage marks.'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: emailController,
                        decoration: const InputDecoration(
                          labelText: 'School email',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (ambiguousOptions.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text('Multiple universities match this domain. Select one:'),
                        const SizedBox(height: 8),
                        AppSelect<String>(
                          value: selectedUniversityId,
                          items: ambiguousOptions.map((option) => option.universityId).toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              selectedUniversityId = value;
                            });
                          },
                          labelBuilder: (id) {
                            for (final option in ambiguousOptions) {
                              if (option.universityId == id) {
                                return option.displayName;
                              }
                            }
                            return id;
                          },
                        ),
                      ],
                      if (pendingEmail != null && pendingEmail.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('Pending email-link context found for: $pendingEmail'),
                      ],
                    ],
                    if (loading) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                    ],
                    if (infoMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(infoMessage!, style: const TextStyle(color: Colors.green)),
                    ],
                    if (errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(errorMessage!, style: const TextStyle(color: Colors.red)),
                    ],
                  ],
                ),
              ),
              actions: [
                if (state.signedIn)
                  TextButton(
                    onPressed: loading
                        ? null
                        : () async {
                            await _maintenanceService.signOut();
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                    child: const Text('Sign out'),
                  )
                else ...[
                  TextButton(
                    onPressed: loading
                        ? null
                        : () async {
                            setDialogState(() {
                              loading = true;
                              infoMessage = null;
                              errorMessage = null;
                            });

                            try {
                              await _maintenanceService.sendMaintenanceEmailLink(
                                email: emailController.text.trim(),
                                activeUniversityId: widget.universityId,
                                selectedUniversityId: selectedUniversityId,
                              );

                              setDialogState(() {
                                infoMessage = 'Sign-in link sent. Open the link in this browser to complete sign-in.';
                              });
                            } on TenantAmbiguityException catch (error) {
                              final options = error.options;
                              String? defaultSelection;
                              for (final option in options) {
                                if (option.universityId == widget.universityId) {
                                  defaultSelection = option.universityId;
                                  break;
                                }
                              }
                              defaultSelection ??= options.first.universityId;

                              setDialogState(() {
                                ambiguousOptions = options;
                                selectedUniversityId = defaultSelection;
                                infoMessage = 'Multiple universities share this email domain. Choose the correct tenant and send again.';
                              });
                            } catch (error) {
                              setDialogState(() {
                                errorMessage = '$error';
                              });
                            } finally {
                              setDialogState(() {
                                loading = false;
                              });
                            }
                          },
                    child: const Text('Send sign-in link'),
                  ),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () async {
                            setDialogState(() {
                              loading = true;
                              infoMessage = null;
                              errorMessage = null;
                            });

                            try {
                              final result = await _maintenanceService.completePendingEmailLinkIfPresent(
                                activeUniversityId: widget.universityId,
                              );
                              setDialogState(() {
                                if (result.isError) {
                                  errorMessage = result.message;
                                } else {
                                  infoMessage = result.message;
                                }
                              });

                              if (result.status == PendingLinkCompletionStatus.completed && context.mounted) {
                                Navigator.of(context).pop();
                              }
                            } catch (error) {
                              setDialogState(() {
                                errorMessage = '$error';
                              });
                            } finally {
                              setDialogState(() {
                                loading = false;
                              });
                            }
                          },
                    child: const Text('Complete pending link'),
                  ),
                ],
                TextButton(
                  onPressed: loading ? null : () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );

    emailController.dispose();
  }
}
