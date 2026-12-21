/* Original synthesized otter-like vocal effects; no external audio files. */
(function(root){
  'use strict';
  // Each note: [start seconds, duration, start Hz, end Hz, peak gain, waveform].
  const patterns = Object.freeze({
    happy: [[0,.16,720,1150,.15,'sine'],[.20,.19,850,1450,.14,'triangle'],[.43,.25,1000,1250,.12,'sine']],
    tired: [[0,.52,430,180,.15,'triangle'],[.63,.35,220,145,.10,'sine']],
    hungry: [[0,.20,280,480,.15,'triangle'],[.24,.15,460,220,.12,'triangle'],[.48,.32,250,620,.13,'sine']],
    feverish: [[0,.13,620,800,.14,'triangle'],[.17,.13,700,910,.13,'triangle'],[.36,.40,610,260,.16,'triangle']],
    scared: [[0,.18,950,1850,.16,'triangle'],[.23,.20,1650,1050,.14,'sine'],[.48,.16,1000,680,.10,'sine']],
    worried: [[0,.30,580,420,.12,'sine'],[.37,.30,480,640,.13,'triangle'],[.75,.26,490,350,.10,'sine']],
    sleeping: [[0,.65,130,92,.12,'triangle'],[.82,.55,105,72,.10,'sine']]
  });
  function createSoundPlayer(makeContext){
    let ctx=null,master=null,enabled=false,volume=.5,last=null,voices=[];
    function stop(){for(const voice of voices){try{voice.stop();}catch{}}voices=[];}
    function play(mood){
      if(!enabled||!ctx||ctx.state!=='running'||!patterns[mood])return false;
      stop(); const t=ctx.currentTime+.025;
      for(const [offset,duration,from,to,peak,wave] of patterns[mood]){
        const osc=ctx.createOscillator(),gain=ctx.createGain(),start=t+offset,end=start+duration;
        osc.type=wave;osc.frequency.setValueAtTime(from,start);osc.frequency.exponentialRampToValueAtTime(to,end);
        gain.gain.setValueAtTime(.0001,start);gain.gain.exponentialRampToValueAtTime(peak,start+Math.min(.045,duration/3));gain.gain.exponentialRampToValueAtTime(.0001,end);
        osc.connect(gain);gain.connect(master);osc.onended=()=>{voices=voices.filter(v=>v!==osc);osc.disconnect();gain.disconnect();};voices.push(osc);osc.start(start);osc.stop(end+.01);
      }
      return true;
    }
    return {get enabled(){return enabled;},async enable(){try{if(!ctx){ctx=makeContext();master=ctx.createGain();master.gain.value=volume;master.connect(ctx.destination);}await ctx.resume();enabled=ctx.state==='running';return enabled;}catch{enabled=false;return false;}},disable(){enabled=false;stop();},setVolume(v){volume=Math.max(0,Math.min(1,Number(v)||0));if(master)master.gain.value=volume;},transition(mood,valid=true,mode='live'){if(!valid){last=null;return false;}const key=mode+':'+mood;if(key===last)return false;last=key;return play(mood);},replay(mood){return play(mood);}};
  }
  const api={patterns,createSoundPlayer};
  if(typeof module==='object'&&module.exports)module.exports=api;
  else root.NubiiSounds=api;
})(typeof window!=='undefined'?window:globalThis);
