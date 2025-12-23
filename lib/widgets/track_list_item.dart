import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../models/track_model.dart';
import '../services/audio_player_service.dart';
import '../services/download_service.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';
import '../screens/player_screen.dart';

class TrackListItem extends StatelessWidget {
  final Track track;
  final VoidCallback? onTap;
  final bool showDownloadButton;
  final bool showMoreButton;

  const TrackListItem({
    Key? key,
    required this.track,
    this.onTap,
    this.showDownloadButton = true,
    this.showMoreButton = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final playerService = AudioPlayerService.instance;
    final downloadService = DownloadService.instance;
    final isCurrentTrack = playerService.currentTrack?.id == track.id;
    final isPlaying = isCurrentTrack && playerService.isPlaying;

    return InkWell(
      onTap: onTap ?? () => _playTrack(context),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingMedium,
          vertical: AppTheme.spacingSmall,
        ),
        decoration: BoxDecoration(
          color: isCurrentTrack 
              ? AppTheme.primaryGreen.withOpacity(0.1)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            // Album Artwork
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
              child: track.artworkUrl != null
                  ? CachedNetworkImage(
                      imageUrl: track.artworkUrl!,
                      width: 56,
                      height: 56,
                      memCacheWidth: 112, // 2x for Retina
                      memCacheHeight: 112,
                      maxWidthDiskCache: 112,
                      maxHeightDiskCache: 112,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        width: 56,
                        height: 56,
                        color: AppTheme.surfaceColor,
                        child: const Icon(Icons.music_note, color: AppTheme.textSecondary),
                      ),
                      errorWidget: (context, url, error) => Container(
                        width: 56,
                        height: 56,
                        color: AppTheme.surfaceColor,
                        child: const Icon(Icons.music_note, color: AppTheme.textSecondary),
                      ),
                    )
                  : Container(
                      width: 56,
                      height: 56,
                      color: AppTheme.surfaceColor,
                      child: const Icon(Icons.music_note, color: AppTheme.textSecondary),
                    ),
            ),
            
            const SizedBox(width: AppTheme.spacingMedium),
            
            // Track Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isCurrentTrack ? AppTheme.primaryGreen : AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    track.artist,
                    style: Theme.of(context).textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Download Status/Button
            if (showDownloadButton) ...[
              const SizedBox(width: AppTheme.spacingSmall),
              _buildDownloadButton(context, downloadService),
            ],

            // Playing Indicator or Duration
            const SizedBox(width: AppTheme.spacingSmall),
            if (isPlaying)
              const Icon(
                Icons.graphic_eq,
                color: AppTheme.primaryGreen,
                size: 20,
              )
            else
              Text(
                track.durationString,
                style: Theme.of(context).textTheme.bodySmall,
              ),

            // More Button
            if (showMoreButton) ...[
              IconButton(
                icon: const Icon(Icons.more_vert, size: 20),
                color: AppTheme.textSecondary,
                onPressed: () => _showMoreOptions(context),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadButton(BuildContext context, DownloadService downloadService) {
    if (track.isDownloaded) {
      return const Icon(
        Icons.download_done,
        color: AppTheme.primaryGreen,
        size: 20,
      );
    }

    final downloadProgress = downloadService.downloads[track.id];
    if (downloadProgress != null) {
      switch (downloadProgress.status) {
        case DownloadStatus.queued:
          return const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.textSecondary),
            ),
          );
        case DownloadStatus.downloading:
          return SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              value: downloadProgress.progress,
              strokeWidth: 2,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
            ),
          );
        case DownloadStatus.completed:
          return const Icon(
            Icons.download_done,
            color: AppTheme.primaryGreen,
            size: 20,
          );
        case DownloadStatus.failed:
          return const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 20,
          );
      }
    }

    return IconButton(
      icon: const Icon(Icons.download, size: 20),
      color: AppTheme.textSecondary,
      onPressed: () => _downloadTrack(context),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
    );
  }

  void _playTrack(BuildContext context) async {
    final playerService = AudioPlayerService.instance;
    
    // Show loading indicator if track is not downloaded (will need to stream)
    if (!track.isDownloaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20, 
                height: 20, 
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text('Loading ${track.title}...')),
            ],
          ),
          backgroundColor: AppTheme.cardBackground,
          duration: const Duration(seconds: 10),
        ),
      );
    }
    
    try {
      // Start playing the track
      await playerService.playTrack(track);
      
      // Clear snackbar
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      
      // Navigate to player screen (like Spotify does)
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const PlayerScreen(),
          ),
        );
      }
    } catch (e) {
      // Show error if playback fails
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to play: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }


  void _downloadTrack(BuildContext context) async {
    final downloadService = DownloadService.instance;
    
    // Save track to database first
    await DatabaseService.instance.insertTrack(track);
    
    // Start download
    await downloadService.downloadTrack(track);
    
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Downloading ${track.title}...'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppTheme.cardBackground,
        ),
      );
    }
  }

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.queue_music),
            title: const Text('Add to queue'),
            onTap: () {
              final playerService = AudioPlayerService.instance;
              playerService.addToQueue(track);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Added to queue'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          ListTile(
            leading: Icon(
              track.isDownloaded ? Icons.delete : Icons.download,
            ),
            title: Text(track.isDownloaded ? 'Delete download' : 'Download'),
            onTap: () async {
              Navigator.pop(context);
              if (track.isDownloaded) {
                final downloadService = DownloadService.instance;
                await downloadService.deleteDownload(track);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Download deleted')),
                );
              } else {
                _downloadTrack(context);
              }
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
