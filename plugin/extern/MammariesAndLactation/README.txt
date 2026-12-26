MAL_API.h - the C++ API of "Mammaries And Lactation" 2.0.0 (NymphoElf, GPL-3.0).

Vendored verbatim, never edited here. Only its interface struct is used: the
plugin asks MammariesAndLactation.dll for it at runtime, nothing is linked and
nothing of the mod is redistributed.

Source:  the header the mod's author hands to integrators
Taken:   2026-12-26
sha256:  d2d1a6359dcfec1182976dbdd37beb735df66378f251581c17a91d02206f2027

Checked against the 2.0.0 DLL and its PDB:
- the vtable has the 18 functions in the header's order;
- the DLL exports the request function as "RequestMALAPI". The header asks for
  "RequestMALRAPI", which that DLL does not export, so the header's own
  RequestAPI() returns null. src\Mal.cpp asks for both names;
- called through this header, the DLL returned the stored milk, limit and percent
  put into its actor map, and 0 for an actor that is not in it;
- each getter call writes a line to MAL's log, one with null a warning;
- MAL registers its own Papyrus getters for the main thread, and its actor map
  has no lock: call the interface from the main thread only.
