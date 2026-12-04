// PillarOS.HC - Separate "Pillar" mini-OS in HolyC (640x480, 16-color)
// Replaces EyeOS / Shaft terminology with Pillar / Foundation terminology.

#define PILLAR_MAIL_LEN 96

class CPillarLink
{
  Bool  active;
  U8    to_pillar[PILLAR_MAIL_LEN];     // Message sent from Foundation (TempleOS) -> PillarOS
  Bool  has_to_pillar;
  U8    from_pillar[PILLAR_MAIL_LEN];   // Message sent from PillarOS -> Foundation (TempleOS)
  Bool  has_from_pillar;
  I64   beam_speed;                     // Steps per tick (-12..12)
  I64   beam_color;                     // TempleOS 16-color index (0..15)
};

class CPillarOS
{
  Bool         running;
  I64          ticks;
  I64          beam_pos;                // -100..100 position of the energy/light beam
  I64          beam_speed;              // Speed when flowing (-12..12; default 6)
  I64          saved_speed;             // Restored when unpausing
  I64          beam_color;              // 16-color index (default LTRED)
  Bool         beamed;                  // Whether the beam is active inside the pillar
  U8           cmd_buf[64];
  I64          cmd_len;
  U8           status[96];
  CPillarLink *link;
};

U8 *PillarColorName(I64 c)
{
  switch (c & 15)
  {
    case BLACK:     return "BLACK";
    case BLUE:      return "BLUE";
    case GREEN:     return "GREEN";
    case CYAN:      return "CYAN";
    case RED:       return "RED";
    case PURPLE:    return "PURPLE";
    case BROWN:     return "BROWN";
    case LTGRAY:    return "LTGRAY";
    case DKGRAY:    return "DKGRAY";
    case LTBLUE:    return "LTBLUE";
    case LTGREEN:   return "LTGREEN";
    case LTCYAN:    return "LTCYAN";
    case LTRED:     return "LTRED";
    case LTPURPLE:  return "LTPURPLE";
    case YELLOW:    return "YELLOW";
    case WHITE:     return "WHITE";
    default:        return "LTRED";
  }
}

I64 PillarParseColor(U8 *name)
{
  if (!StrCmp(name, "black"))    return BLACK;
  if (!StrCmp(name, "blue"))     return BLUE;
  if (!StrCmp(name, "green"))    return GREEN;
  if (!StrCmp(name, "cyan"))     return CYAN;
  if (!StrCmp(name, "red"))      return RED;
  if (!StrCmp(name, "purple"))   return PURPLE;
  if (!StrCmp(name, "brown"))    return BROWN;
  if (!StrCmp(name, "ltgray"))   return LTGRAY;
  if (!StrCmp(name, "dkgray"))   return DKGRAY;
  if (!StrCmp(name, "ltblue"))   return LTBLUE;
  if (!StrCmp(name, "ltgreen"))  return LTGREEN;
  if (!StrCmp(name, "ltcyan"))   return LTCYAN;
  if (!StrCmp(name, "ltred"))    return LTRED;
  if (!StrCmp(name, "ltpurple")) return LTPURPLE;
  if (!StrCmp(name, "yellow"))   return YELLOW;
  if (!StrCmp(name, "white"))    return WHITE;
  return -1;
}

U0 PillarPostToFoundation(CPillarOS *os, U8 *msg)
{
  if (!os->link) return;
  StrPrint(os->link->from_pillar, "%s", msg);
  os->link->has_from_pillar = TRUE;
  os->link->beam_speed = os->beam_speed;
  os->link->beam_color = os->beam_color;
}

U0 PillarPollFoundationInbox(CPillarOS *os)
{
  if (!os->link) return;
  if (os->link->has_to_pillar)
  {
    StrPrint(os->status, "Foundation msg: %s", os->link->to_pillar);
    os->link->has_to_pillar = FALSE;
  }
}

U0 PillarDrawColumn(CDC *dc, CPillarOS *os, I64 cx, I64 cy)
{
  I64 col_h     = 140;
  I64 col_w     = 44;
  I64 core_ry   = 80;
  I64 core_rx   = 16;
  I64 y, x_left, x_right, inner_w;

  // Vertical stone/marble pillar tapering slightly toward the capital at the top
  for (y = -col_h; y <= col_h; y++)
  {
    F64 t = ToF64(col_h - y) / ToF64(2 * col_h); // 0.0 (base) .. 1.0 (capital)
    F64 taper = 1.0 - 0.18 * t;
    I64 half_w = ToI64(ToF64(col_w) * taper);
    if (half_w < 12) half_w = 12;

    // Carve out the hollow central channel inside the pillar
    if (AbsI64(y) < core_ry)
    {
      F64 ny = ToF64(y) / ToF64(core_ry);
      F64 span = Sqrt(1.0 - ny * ny);
      inner_w = ToI64(span * ToF64(core_rx));
      x_left  = cx - half_w;
      x_right = cx + half_w;

      dc->color = LTGRAY;
      GrLine(dc, x_left, cy + y, cx - inner_w - 1, cy + y);
      dc->color = WHITE;
      GrLine(dc, cx - inner_w, cy + y, cx - inner_w, cy + y);
      dc->color = BLACK;
      GrLine(dc, cx - inner_w + 1, cy + y, cx + inner_w - 1, cy + y);
      dc->color = WHITE;
      GrLine(dc, cx + inner_w, cy + y, cx + inner_w, cy + y);
      dc->color = LTGRAY;
      GrLine(dc, cx + inner_w + 1, cy + y, x_right, cy + y);
    }
    else
    {
      dc->color = LTGRAY;
      GrLine(dc, cx - half_w, cy + y, cx + half_w, cy + y);
      dc->color = WHITE;
      GrLine(dc, cx - half_w, cy + y, cx - half_w, cy + y);
    }
  }

  // Base pedestal and top capital bars
  dc->color = WHITE;
  GrRect(dc, cx - col_w - 14, cy + col_h, (col_w + 14) * 2, 10);
  GrRect(dc, cx - col_w - 10, cy - col_h - 10, (col_w + 10) * 2, 10);

  // Horizontal beam passing through the core of the pillar
  if (os->beamed || os->beam_pos != 0)
  {
    I64 by = cy + (os->beam_pos * core_ry) / 100;
    dc->color = os->beam_color & 15;
    GrLine(dc, cx - 130, by, cx + 130, by);
    GrLine(dc, cx - 130, by - 1, cx + 130, by - 1);
  }
}

U0 PillarOSInit(CPillarOS *os, CPillarLink *link)
{
  MemSet(os, 0, sizeof(CPillarOS));
  os->running = TRUE;
  os->beamed = TRUE;
  os->beam_speed = 6;
  os->saved_speed = 6;
  os->beam_color = LTRED;
  os->link = link;

  if (link)
  {
    link->active = TRUE;
    link->beam_speed = os->beam_speed;
    link->beam_color = os->beam_color;
    PillarPollFoundationInbox(os);
  }

  if (!os->status[0])
    StrCpy(os->status, "PillarOS ready. Type 'help' or use hotkeys.");
}

U0 PillarSetSpeed(CPillarOS *os, I64 spd)
{
  if (spd > 12)  spd = 12;
  if (spd < -12) spd = -12;
  os->beam_speed = spd;
  if (spd != 0) os->saved_speed = spd;
  if (os->link) os->link->beam_speed = os->beam_speed;
  StrPrint(os->status, "Pillar beam speed: %d", os->beam_speed);
}

U0 PillarSetColor(CPillarOS *os, I64 col)
{
  os->beam_color = col & 15;
  if (os->link) os->link->beam_color = os->beam_color;
  StrPrint(os->status, "Pillar beam color: %s", PillarColorName(os->beam_color));
}

U0 PillarOSExec(CPillarOS *os)
{
  U8 arg1[32];
  os->cmd_buf[os->cmd_len] = 0;

  if (!StrCmp(os->cmd_buf, "beam"))
  {
    os->beamed = !os->beamed;
    StrPrint(os->status, "Pillar beam: %s", os->beamed ? "ACTIVE" : "OFF");
  }
  else if (!StrCmp(os->cmd_buf, "flow"))
  {
    if (os->beam_speed == 0)
      PillarSetSpeed(os, os->saved_speed ? os->saved_speed : 6);
    else
      PillarSetSpeed(os, -os->beam_speed);
  }
  else if (!StrCmp(os->cmd_buf, "stop"))
  {
    os->beam_speed = 0;
    os->beam_pos = 0;
    if (os->link) os->link->beam_speed = 0;
    StrCpy(os->status, "Pillar beam stopped and centered.");
  }
  else if (!StrNCmp(os->cmd_buf, "speed ", 6))
  {
    I64 v = Str2I64(os->cmd_buf + 6);
    PillarSetSpeed(os, v);
  }
  else if (!StrNCmp(os->cmd_buf, "color ", 6))
  {
    StrCpy(arg1, os->cmd_buf + 6);
    StrLwr(arg1);
    I64 c = PillarParseColor(arg1);
    if (c >= 0)
      PillarSetColor(os, c);
    else
      StrPrint(os->status, "Unknown color: %s", os->cmd_buf + 6);
  }
  else if (!StrNCmp(os->cmd_buf, "send ", 5))
  {
    PillarPostToFoundation(os, os->cmd_buf + 5);
    StrPrint(os->status, "Sent to foundation: %s", os->cmd_buf + 5);
  }
  else if (!StrCmp(os->cmd_buf, "help"))
  {
    StrCpy(os->status, "Cmds: beam | flow | stop | speed <n> | color <name> | send <msg> | exit");
  }
  else if (!StrCmp(os->cmd_buf, "exit") || !StrCmp(os->cmd_buf, "quit"))
  {
    PillarPostToFoundation(os, "PillarOS closed by user.");
    os->running = FALSE;
  }
  else if (os->cmd_len > 0)
  {
    StrPrint(os->status, "Unknown pillar cmd: %s", os->cmd_buf);
  }

  os->cmd_len = 0;
  os->cmd_buf[0] = 0;
}

U0 PillarOSRunWithLink(CPillarLink *link = NULL)
{
  CPillarOS os;
  CDC *dc = DCAlias(gr.dc, Fs);
  I64 ch, sc;

  PillarOSInit(&os, link);

  while (os.running)
  {
    PillarPollFoundationInbox(&os);

    DCFill(dc, BLACK);

    dc->color = LTCYAN;
    GrPrint(dc, 24, 18, "PILLAR_OS v1.0 // Standalone Pillar Kernel");
    dc->color = LTGRAY;
    GrPrint(dc, 24, 38, "Speed: %d   Color: %s   Beam: %s",
            os.beam_speed,
            PillarColorName(os.beam_color),
            os.beamed ? "ON" : "OFF");

    PillarDrawColumn(dc, &os, GR_WIDTH >> 1, GR_HEIGHT >> 1);

    dc->color = YELLOW;
    GrPrint(dc, 24, 395, "Status: %s", os.status);
    dc->color = WHITE;
    GrPrint(dc, 24, 420, "pillar> %s_", os.cmd_buf);
    dc->color = DKGRAY;
    GrPrint(dc, 24, 448, "[+/-] speed  [c] color  [b] beam  [space] stop/go  [q/esc] foundation");

    if (os.beam_speed != 0)
    {
      os.beam_pos += os.beam_speed;
      if (os.beam_pos > 100)  os.beam_pos = -100;
      if (os.beam_pos < -100) os.beam_pos = 100;
    }

    os.ticks++;

    if (ScanKey(&ch, &sc))
    {
      if ((ch == CH_ESC || ch == 'q' || ch == 'Q') && os.cmd_len == 0)
      {
        PillarPostToFoundation(&os, "Returned to foundation via hotkey.");
        os.running = FALSE;
      }
      else if (ch == CH_SPACE && os.cmd_len == 0)
      {
        if (os.beam_speed == 0)
          PillarSetSpeed(&os, os.saved_speed ? os.saved_speed : 6);
        else
        {
          os.saved_speed = os.beam_speed;
          PillarSetSpeed(&os, 0);
        }
      }
      else if ((ch == 'b' || ch == 'B') && os.cmd_len == 0)
      {
        os.beamed = !os.beamed;
        StrPrint(os.status, "Pillar beam: %s", os.beamed ? "ACTIVE" : "OFF");
      }
      else if ((ch == 'c' || ch == 'C') && os.cmd_len == 0)
      {
        PillarSetColor(&os, (os.beam_color + 1) & 15);
      }
      else if ((ch == '+' || ch == '=') && os.cmd_len == 0)
      {
        PillarSetSpeed(&os, os.beam_speed + 1);
      }
      else if ((ch == '-' || ch == '_') && os.cmd_len == 0)
      {
        PillarSetSpeed(&os, os.beam_speed - 1);
      }
      else if (ch == '\n' || ch == '\r')
      {
        PillarOSExec(&os);
      }
      else if (ch == CH_BACKSPACE)
      {
        if (os.cmd_len > 0)
        {
          os.cmd_len--;
          os.cmd_buf[os.cmd_len] = 0;
        }
      }
      else if (ch >= 32 && ch < 127 && os.cmd_len < 62)
      {
        os.cmd_buf[os.cmd_len++] = ch;
        os.cmd_buf[os.cmd_len] = 0;
      }
    }

    Sleep(25);
  }

  if (os.link) os.link->active = FALSE;
  DCDel(dc);
}

U0 PillarOSMain()
{
  PillarOSRunWithLink(NULL);
}
