------------------------------------------------------------------------------
--  balisa.balise - Eurobalise telegram decoding.
--
--  A Eurobalise transmits either a 341-bit "short" telegram or a 1023-bit
--  "long" telegram. After de-shaping and de-scrambling by the BTM (Balise
--  Transmission Module) the payload is delivered to this package as an
--  octet stream prefixed with a 16-bit length and suffixed with the
--  shaped-CRC residue (already verified by the BTM). We re-verify the
--  application-layer CRC-32 (polynomial 0x04C11DB7, IEEE 802.3) here as a
--  defence-in-depth check.
--
--  The decoder is purely functional: it does not allocate and does not
--  raise on parse error - errors are returned in the Status field.
------------------------------------------------------------------------------

pragma SPARK_Mode (On);

with Balisa.Types; use Balisa.Types;

package Balisa.Balise is

   type Telegram_Status is
     (Ok, Bad_Length, Bad_Crc, Unknown_Packet, Reserved_Bits);

   type Balise_Id is record
      Country : U16;     --  NID_C, 10 bits
      Group   : U16;     --  NID_BG, 14 bits
      Number  : U8;      --  N_PIG, 3 bits (position in group)
      Total   : U8;      --  N_TOTAL, 3 bits (group size)
   end record;

   type Telegram (Status : Telegram_Status := Ok) is record
      case Status is
         when Ok =>
            Id          : Balise_Id;
            Q_Updown    : Boolean;        --  uplink (true) vs downlink
            Q_Static    : Boolean;        --  static balise (true) vs infill
            Linking_Dist : Distance_Cm;   --  distance to next BG (M_DUP=00)
            Linking_Acc  : Distance_Cm;   --  Q_LOCACC, accuracy window
            Payload_Len  : Natural;       --  bytes of MA / packet payload
            Payload      : U8_Array_Type (1 .. 256);
         when others =>
            null;
      end case;
   end record;

   --  Decode a raw octet stream into a Telegram.
   procedure Decode (Raw : U8_Array_Type; T : out Telegram);

   --  Verify that two consecutive balises in a linked group are spatially
   --  consistent: the measured distance between them must lie within the
   --  expected linking window [D - Acc, D + Acc].
   --
   --  Returns True if linking is consistent, False otherwise. A False
   --  return shall trigger transition to Trip mode (SUBSET-026 §3.16).
   function Linking_Ok
     (Expected : Distance_Cm;
      Window   : Distance_Cm;
      Measured : Delta_Cm) return Boolean;

   --  CRC-32/IEEE-802.3 over the supplied octets.
   function Crc32 (Data : U8_Array_Type) return U32;

private
end Balisa.Balise;
