import 'dart:ui';
import 'dart:html' as html;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:just_audio/just_audio.dart';

void main(){ WidgetsFlutterBinding.ensureInitialized(); runApp(const FalcoWebPlayerApp()); }

class FalcoWebPlayerApp extends StatelessWidget {
 const FalcoWebPlayerApp({super.key});
 static const gold=Color(0xFFFFC85A), red=Color(0xFFE21D35), blue=Color(0xFF168BFF);
 @override Widget build(BuildContext context)=>MaterialApp(
  title:'FALCO PLAYER',debugShowCheckedModeBanner:false,
  theme:ThemeData(brightness:Brightness.dark,scaffoldBackgroundColor:const Color(0xFF05060A),
   colorScheme:const ColorScheme.dark(primary:gold,secondary:red),useMaterial3:true),
  home:const FalcoWebLibrary());
}
class _WebTrack { const _WebTrack(this.name,this.url,this.type); final String name,url,type; }
class FalcoWebLibrary extends StatefulWidget {
 const FalcoWebLibrary({super.key});
 @override State<FalcoWebLibrary> createState()=>_FalcoWebLibraryState();
}
class _FalcoWebLibraryState extends State<FalcoWebLibrary>{
 final AudioPlayer _player=AudioPlayer(); final List<_WebTrack> _tracks=[]; final List<String> _urls=[];
 bool _busy=false; String? _error;
 Future<void> _addMusic() async{
  setState(()=>_busy=true); _error=null;
  try{
   final result=await FilePicker.platform.pickFiles(type:FileType.audio,allowMultiple:true,withData:true);
   if(result==null)return;
   final added=< _WebTrack>[];
   for(final file in result.files){
    final bytes=file.bytes; if(bytes==null||bytes.isEmpty)continue;
    final ext=(file.extension??'').toLowerCase();
    final mime=switch(ext){'mp3'=>'audio/mpeg','m4a'=>'audio/mp4','wav'=>'audio/wav','ogg'=>'audio/ogg','flac'=>'audio/flac','aac'=>'audio/aac','opus'=>'audio/opus',_=>'application/octet-stream'};
    final url=html.Url.createObjectUrlFromBlob(html.Blob([bytes],mime)); _urls.add(url);
    added.add(_WebTrack(file.name.replaceFirst(RegExp(r'\.[^.]+$'),''),url,ext.isEmpty?'AUDIO':ext.toUpperCase()));
   }
   if(added.isEmpty){if(mounted)setState(()=>_error='Selected audio files could not be read.');return;}
   final first=_tracks.length; _tracks.addAll(added);
   await _player.setAudioSource(ConcatenatingAudioSource(children:_tracks.map((t)=>AudioSource.uri(Uri.parse(t.url),tag:t.name)).toList()),initialIndex:first);
   await _player.play();
  }catch(e){if(mounted)setState(()=>_error='Could not load audio: '+e.toString());}
  finally{if(mounted)setState(()=>_busy=false);}
 }
 Future<void> _playIndex(int i)async{await _player.seek(Duration.zero,index:i);await _player.play();}
 String _time(Duration d)=>d.inMinutes.toString().padLeft(2,'0')+':'+d.inSeconds.remainder(60).toString().padLeft(2,'0');
 @override void dispose(){_player.dispose();for(final u in _urls){html.Url.revokeObjectUrl(u);}super.dispose();}
 @override
 Widget build(BuildContext context) {
  const gold = FalcoWebPlayerApp.gold;
  return Scaffold(
   body: Stack(
    children: [
     const Positioned.fill(
      child: DecoratedBox(
       decoration: BoxDecoration(
        gradient: RadialGradient(
         center: Alignment(-.2, -.55),
         radius: 1.25,
         colors: [Color(0xFF25202A), Color(0xFF0B0D15), Color(0xFF030407)],
        ),
       ),
      ),
     ),
     Positioned(top: 100, left: -130, child: _glow(280, FalcoWebPlayerApp.blue.withOpacity(.18))),
     Positioned(top: 250, right: -140, child: _glow(330, FalcoWebPlayerApp.red.withOpacity(.2))),
     SafeArea(
      child: Center(
       child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: CustomScrollView(
         slivers: <Widget>[
          SliverToBoxAdapter(
           child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Row(
             children: [
              Container(
               width: 46, height: 46,
               decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: gold),
                gradient: const LinearGradient(colors: [Color(0xFF30252A), Color(0xFF090A0E)]),
                boxShadow: [BoxShadow(color: gold.withOpacity(.2), blurRadius: 18)],
               ),
               child: const Icon(Icons.bolt_rounded, color: gold, size: 28),
              ),
              const SizedBox(width: 12),
              const Expanded(
               child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                 Text('FALCO PLAYER', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: 2)),
                 Text('YOUR MUSIC. YOUR CONTROL.', style: TextStyle(fontSize: 9, color: Color(0xFFFFD98A), letterSpacing: 2)),
                ],
               ),
              ),
              _icon(Icons.palette_outlined),
              const SizedBox(width: 8),
              _icon(Icons.settings_rounded),
             ],
            ),
           ),
          ),
          SliverToBoxAdapter(
           child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
            child: ClipRRect(
             borderRadius: BorderRadius.circular(32),
             child: Stack(
              children: [
               Container(
                height: 390,
                decoration: BoxDecoration(
                 borderRadius: BorderRadius.circular(32),
                 border: Border.all(color: gold.withOpacity(.6)),
                 gradient: const LinearGradient(colors: [Color(0xFF24232A), Color(0xFF08090D), Color(0xFF170A10)]),
                 boxShadow: [BoxShadow(color: gold.withOpacity(.14), blurRadius: 28)],
                ),
               ),
               Positioned.fill(child: SvgPicture.asset('assets/images/falco_king.svg', fit: BoxFit.cover)),
               Positioned(top: 14, left: 16, child: _pill('FALCO • ROYAL EDITION', gold)),
               Positioned(bottom: 14, right: 14, child: _pill('⚡ POWERED BY FALCO', Colors.white)),
              ],
             ),
            ),
           ),
          ),
          SliverToBoxAdapter(
           child: _glass(
            margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            padding: const EdgeInsets.all(18),
            child: Column(
             children: [
              Row(
               children: [
                Container(
                 width: 52, height: 52,
                 decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: gold.withOpacity(.7)),
                  gradient: const LinearGradient(colors: [Color(0xFF392915), Color(0xFF171923)]),
                 ),
                 child: const Icon(Icons.music_note_rounded, color: gold, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                 child: StreamBuilder<SequenceState?>(
                  stream: _player.sequenceStateStream,
                  builder: (context, snapshot) {
                   final index = snapshot.data?.currentIndex;
                   final name = index != null && index < _tracks.length ? _tracks[index].name : 'Choose your soundtrack';
                   return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                     Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                     const SizedBox(height: 4),
                     const Text('FALCO CENTER • NOW PLAYING', style: TextStyle(color: Color(0xFFFFD27A), fontSize: 9, letterSpacing: 1)),
                    ],
                   );
                  },
                 ),
                ),
                _pill('HI-FI', gold),
               ],
              ),
              const SizedBox(height: 16),
              SizedBox(
               height: 34,
               child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(38, (i) => Container(
                 width: 4,
                 height: (7 + (i * 17 + i * i * 3) % 27).toDouble(),
                 decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  gradient: LinearGradient(
                   begin: Alignment.bottomCenter, end: Alignment.topCenter,
                   colors: [gold, i % 3 == 0 ? FalcoWebPlayerApp.red : gold.withOpacity(.4)],
                  ),
                 ),
                )),
               ),
              ),
              StreamBuilder<Duration>(
               stream: _player.positionStream,
               builder: (context, positionSnapshot) {
                return StreamBuilder<Duration?>(
                 stream: _player.durationStream,
                 builder: (context, durationSnapshot) {
                  final position = positionSnapshot.data ?? Duration.zero;
                  final duration = durationSnapshot.data ?? Duration.zero;
                  final maxValue = duration.inMilliseconds.toDouble();
                  final value = position.inMilliseconds.toDouble().clamp(0.0, maxValue > 0 ? maxValue : 1.0);
                  return Column(
                   children: [
                    Slider(
                     value: value, max: maxValue > 0 ? maxValue : 1,
                     onChanged: maxValue <= 0 ? null : (x) => _player.seek(Duration(milliseconds: x.round())),
                     activeColor: gold, inactiveColor: Colors.white24,
                    ),
                    Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                      Text(_time(position), style: const TextStyle(color: Colors.white60, fontSize: 11)),
                      Text(_time(duration), style: const TextStyle(color: Colors.white60, fontSize: 11)),
                     ],
                    ),
                   ],
                  );
                 },
                );
               },
              ),
              const SizedBox(height: 8),
              StreamBuilder<PlayerState>(
               stream: _player.playerStateStream,
               builder: (context, snapshot) {
                final playing = snapshot.data?.playing ?? false;
                return Row(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                  _control(Icons.shuffle_rounded, () => _player.setShuffleModeEnabled(!_player.shuffleModeEnabled), true),
                  const SizedBox(width: 12),
                  _control(Icons.skip_previous_rounded, _player.seekToPrevious),
                  const SizedBox(width: 14),
                  Container(
                   decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [Color(0xFFFFE6A1), Color(0xFFD58B18)]),
                    boxShadow: [BoxShadow(color: gold.withOpacity(.35), blurRadius: 24)],
                   ),
                   child: IconButton(
                    iconSize: 34, color: Colors.black,
                    onPressed: playing ? _player.pause : _player.play,
                    icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                   ),
                  ),
                  const SizedBox(width: 14),
                  _control(Icons.skip_next_rounded, _player.seekToNext),
                  const SizedBox(width: 12),
                  StreamBuilder<LoopMode>(
                   stream: _player.loopModeStream,
                   builder: (context, snapshot) {
                    final mode = snapshot.data ?? LoopMode.off;
                    return _control(
                     mode == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                     () => _player.setLoopMode(mode == LoopMode.off ? LoopMode.all : mode == LoopMode.all ? LoopMode.one : LoopMode.off),
                     true, mode != LoopMode.off,
                    );
                   },
                  ),
                 ],
                );
               },
              ),
             ],
            ),
           ),
          ),
          SliverToBoxAdapter(
           child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
             children: [
              const Expanded(child: Text('YOUR MUSIC LIBRARY', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.3))),
              Text('${_tracks.length} TRACKS', style: const TextStyle(color: Colors.white54, fontSize: 10)),
              const SizedBox(width: 10),
              FilledButton.icon(
               onPressed: _busy ? null : _addMusic,
               style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
               icon: const Icon(Icons.add_rounded),
               label: Text(_busy ? 'Loading' : 'Add music'),
              ),
             ],
            ),
           ),
          ),
          if (_error != null)
           SliverToBoxAdapter(
            child: Padding(
             padding: const EdgeInsets.all(12),
             child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ),
           ),
          if (_tracks.isEmpty)
           SliverToBoxAdapter(
            child: _glass(
             margin: const EdgeInsets.fromLTRB(18, 0, 18, 24),
             padding: const EdgeInsets.all(24),
             child: Column(
              children: [
               const Icon(Icons.library_music_rounded, size: 42, color: gold),
               const SizedBox(height: 10),
               const Text('Your library is waiting', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
               const SizedBox(height: 5),
               const Text('Add audio files from your device and let the music begin.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
               const SizedBox(height: 14),
               OutlinedButton.icon(onPressed: _busy ? null : _addMusic, icon: const Icon(Icons.folder_open_rounded), label: const Text('Choose audio files')),
              ],
             ),
            ),
           )
          else
           SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
            sliver: SliverList(
             delegate: SliverChildBuilderDelegate(
              (context, index) {
               final track = _tracks[index];
               return StreamBuilder<int?>(
                stream: _player.currentIndexStream,
                builder: (context, snapshot) {
                 final selected = snapshot.data == index;
                 return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _glass(
                   padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                   child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(selected ? Icons.graphic_eq_rounded : Icons.music_note_rounded, color: selected ? gold : Colors.white70),
                    title: Text(track.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? gold : Colors.white)),
                    subtitle: Text(track.type, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    trailing: Icon(selected ? Icons.volume_up_rounded : Icons.play_arrow_rounded, color: gold),
                    onTap: () => _playIndex(index),
                   ),
                  ),
                 );
                },
               );
              },
              childCount: _tracks.length,
             ),
            ),
           ),
         ],
        ),
       ),
      ),
     ),
    ],
   ),
  );
 }
 Widget _glow(double size,Color color)=>IgnorePointer(child:Container(width:size,height:size,decoration:BoxDecoration(shape:BoxShape.circle,boxShadow:[BoxShadow(color:color,blurRadius:100,spreadRadius:30)])));
 Widget _glass({required Widget child,EdgeInsets margin=EdgeInsets.zero,EdgeInsets padding=EdgeInsets.zero})=>Container(margin:margin,child:ClipRRect(borderRadius:BorderRadius.circular(26),child:BackdropFilter(filter:ImageFilter.blur(sigmaX:18,sigmaY:18),child:Container(padding:padding,decoration:BoxDecoration(color:const Color(0xB8151720),borderRadius:BorderRadius.circular(26),border:Border.all(color:Colors.white.withOpacity(.18)),boxShadow:[BoxShadow(color:FalcoWebPlayerApp.gold.withOpacity(.07),blurRadius:22)]),child:child))));
 Widget _pill(String t,Color c)=>Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:7),decoration:BoxDecoration(color:Colors.black.withOpacity(.48),borderRadius:BorderRadius.circular(30),border:Border.all(color:c.withOpacity(.65))),child:Text(t,style:TextStyle(color:c,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:1)));
 Widget _icon(IconData i)=>Container(decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white.withOpacity(.06),border:Border.all(color:Colors.white.withOpacity(.16))),child:IconButton(onPressed:(){},icon:Icon(i,color:FalcoWebPlayerApp.gold,size:20)));
 Widget _control(IconData i,VoidCallback action,[bool small=false,bool active=false])=>Container(decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white.withOpacity(.045),border:Border.all(color:active?FalcoWebPlayerApp.gold:Colors.white.withOpacity(.16))),child:IconButton(iconSize:small?19:28,onPressed:action,color:active?FalcoWebPlayerApp.gold:Colors.white,icon:Icon(i)));
}
