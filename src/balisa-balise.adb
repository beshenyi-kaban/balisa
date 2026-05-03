pragma SPARK_Mode (On);

with Interfaces; use Interfaces;

package body Balisa.Balise is

   ---------------------------------------------------------------------------
   --  CRC-32/IEEE-802.3 (poly 0x04C11DB7, init 0xFFFFFFFF, reflected
   --  input/output, final xor 0xFFFFFFFF). Bit-by-bit; speed is irrelevant
   --  since telegrams are at most 128 bytes.
   ---------------------------------------------------------------------------

   function Crc32 (Data : U8_Array_Type) return U32 is
      Crc : U32 := 16#FFFF_FFFF#;
   begin
      for I in Data'Range loop
         Crc := Crc xor U32 (Data (I));
         for B in 1 .. 8 loop
            if (Crc and 1) /= 0 then
               Crc := Shift_Right (Crc, 1) xor 16#EDB8_8320#;
            else
               Crc := Shift_Right (Crc, 1);
            end if;
         end loop;
      end loop;
      return Crc;
   end Crc32;

   ---------------------------------------------------------------------------
   --  Read a 16-bit big-endian word from a byte stream. The Eurobalise
   --  application layer is specified MSB-first on the wire.
   ---------------------------------------------------------------------------

   function Get_U16_BE (B : U8_Array_Type; Off : Positive) return U16 is
   begin
      return U16 (B (Off)) or Shift_Left (U16 (B (Off + 1)), 8);
   end Get_U16_BE;

   function Get_U32_BE (B : U8_Array_Type; Off : Positive) return U32 is
   begin
      return       U32 (B (Off))
              or Shift_Left (U32 (B (Off + 1)),  8)
              or Shift_Left (U32 (B (Off + 2)), 16)
              or Shift_Left (U32 (B (Off + 3)), 24);
   end Get_U32_BE;

   ---------------------------------------------------------------------------
   --  Decode
   ---------------------------------------------------------------------------

   procedure Decode (Raw : U8_Array_Type; T : out Telegram) is
      Length        : Natural;
      Computed_Crc  : U32;
      Provided_Crc  : U32;
      Header        : U16;
      Hdr_Country   : U16;
      Hdr_Group     : U16;
   begin
      if Raw'Length < 8 then
         T := (Status => Bad_Length);
         return;
      end if;

      Length := Natural (Get_U16_BE (Raw, Raw'First));
      if Length > Raw'Length then
         T := (Status => Bad_Length);
         return;
      end if;

      --  Last 4 bytes are the application-layer CRC-32.
      Provided_Crc := Get_U32_BE (Raw, Raw'First + Length - 4);
      Computed_Crc := Crc32 (Raw (Raw'First + 2 .. Raw'First + Length - 5));
      if Provided_Crc /= Computed_Crc then
         T := (Status => Bad_Crc);
         return;
      end if;

      --  Header layout (offsets relative to Raw'First):
      --    +2  NID_C (10 bits) | NID_BG (14 bits)  -> 24 bits, 3 bytes
      --    +5  N_PIG (3) | N_TOTAL (3) | Q_UPDOWN (1) | Q_STATIC (1)
      --    +6  Linking distance (16 bits, decimetres)
      --    +8  Q_LOCACC accuracy window (8 bits, metres)
      --    +9  payload ...
      Header      := Get_U16_BE (Raw, Raw'First + 2);
      Hdr_Country := Shift_Right (Header, 6);
      Hdr_Group   := (Header and 16#003F#) * 256 + U16 (Raw (Raw'First + 4));

      declare
         Flags        : constant U8  := Raw (Raw'First + 5);
         Linking_Dm   : constant U16 := Get_U16_BE (Raw, Raw'First + 6);
         Locacc_M     : constant U8  := Raw (Raw'First + 8);
         Payload_Bytes : constant Natural := Length - 9 - 4;
         T_Ok         : Telegram (Status => Ok);
      begin
         T_Ok.Id :=
           (Country => Hdr_Country,
            Group   => Hdr_Group,
            Number  => Shift_Right (Flags, 5) and 16#07#,
            Total   => Shift_Right (Flags, 2) and 16#07#);
         T_Ok.Q_Updown    := (Flags and 16#02#) /= 0;
         T_Ok.Q_Static    := (Flags and 16#01#) /= 0;
         --  Linking distance is on the wire in decimetres (1 dm = 10 cm).
         T_Ok.Linking_Dist := Distance_Cm (Linking_Dm) * 10;
         T_Ok.Linking_Acc  := Distance_Cm (Locacc_M)   * 100;
         T_Ok.Payload_Len  := Payload_Bytes;
         for I in 1 .. Payload_Bytes loop
            T_Ok.Payload (I) := Raw (Raw'First + 8 + I);
         end loop;
         T := T_Ok;
      end;
   end Decode;

   ---------------------------------------------------------------------------
   --  Linking_Ok
   --
   --  We accept the measured inter-balise distance if it lies within
   --  +/- Window of the expected distance. The check uses absolute value
   --  so that a balise group that has been overrun and re-acquired in
   --  reverse direction (shunting) still validates.
   ---------------------------------------------------------------------------

   function Linking_Ok
     (Expected : Distance_Cm;
      Window   : Distance_Cm;
      Measured : Delta_Cm) return Boolean
   is
      Abs_M : constant Distance_Cm :=
        (if Measured >= 0 then Distance_Cm (Measured)
                          else Distance_Cm (-Measured));
   begin
      if Abs_M >= Expected then
         return (Abs_M - Expected) <= Window;
      else
         return (Expected - Abs_M) <= Window;
      end if;
   end Linking_Ok;

end Balisa.Balise;
