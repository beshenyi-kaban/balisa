# Mode transitions reference

Quick reference for the supervision state machine implemented in
`Balisa.Supervision`. See SUBSET-026 §4.4 for the canonical table.

| From | Allowed targets         | Trigger                                    |
|------|-------------------------|--------------------------------------------|
| SB   | FS, OS, SR, SH, UN, SF  | Driver / RBC mode order                    |
| FS   | OS, TR, SF, PT          | OS order, brake intervention, fault, trip  |
| OS   | FS, TR, SF, PT          | FS order, intervention                     |
| SR   | FS, OS, TR, SF          | Authority received, intervention           |
| SH   | SB, SF                  | End of shunting                            |
| UN   | SB, SF                  | Entering equipped territory                |
| TR   | PT                      | Train at standstill                        |
| PT   | SR, SF                  | Driver acknowledgement                     |
| SF   | SB                      | Power cycle / reset                        |

Modes not listed in the "Allowed targets" column for a given row are
forbidden and `Set_Mode` will silently ignore the request.

## Brake commands by mode

| Mode | Brake on entry            |
|------|---------------------------|
| FS, OS, SR | curve-supervised    |
| TR         | EB latched until V=0|
| PT         | inherits previous   |
| SB, SH, UN, SF | none            |

## Note on SR

Staff Responsible is entered after a Trip (PT → SR ack). The supervisor
treats SR identically to FS for the purpose of curve evaluation; the
difference is operational (driver is responsible for route observation
up to the next balise group).
