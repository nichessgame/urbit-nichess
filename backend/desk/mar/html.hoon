::  %html: an HTML file, for the guest page in /web
::
|_  htm=@t
++  grad  %mime
++  grow
  |%
  ++  mime  [/text/html (met 3 htm) htm]
  --
++  grab
  |%
  ++  noun  @t
  ++  mime  |=([p=mite q=octs] (@t q.q))
  --
--
