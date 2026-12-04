// FoundationMain.HC - Main TempleOS ("foundation") script talking to PillarOS

#include "PillarOS.HC";

U0 FoundationSendToPillar(CPillarLink *link, U8 *msg)
{
  StrPrint(link->to_pillar, "%s", msg);
  link->has_to_pillar = TRUE;
}

U0 FoundationReadFromPillar(CPillarLink *link)
{
  if (link->has_from_pillar)
  {
    "Foundation received from PillarOS: %s\n", link->from_pillar;
    link->has_from_pillar = FALSE;
  }
  "Pillar state -> speed: %d, color: %s\n",
      link->beam_speed, PillarColorName(link->beam_color);
}

U0 FoundationRun()
{
  CPillarLink link;
  MemSet(&link, 0, sizeof(CPillarLink));

  FoundationSendToPillar(&link, "Raise pillar with LTGREEN at speed 9");
  link.beam_speed = 9;
  link.beam_color = LTGREEN;

  PillarOSRunWithLink(&link);

  FoundationReadFromPillar(&link);
}

FoundationRun;
