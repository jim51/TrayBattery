using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class Bluetooth
{
    [StructLayout(LayoutKind.Sequential)]
    private struct PropertyKey
    {
        public Guid Format;
        public uint Id;
        public PropertyKey(string format, uint id) { Format = new Guid(format); Id = id; }
    }

    private static readonly PropertyKey Battery = new PropertyKey("104EA319-6EE2-4701-BD47-8DDBF425BBE5", 2);
    private static readonly PropertyKey Container = new PropertyKey("8C7ED206-3F8A-4827-B3AB-AE9E1FAEFC6C", 2);
    private static readonly PropertyKey FriendlyName = new PropertyKey("A45C254E-DF1C-4EFD-8020-67D146A850E0", 14);

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern int CM_Get_Device_ID_List_SizeW(out int length, string filter, int flags);

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern int CM_Get_Device_ID_ListW(string filter, [Out] char[] buffer, int length, int flags);

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern int CM_Locate_DevNodeW(out uint node, string id, int flags);

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)]
    private static extern int CM_Get_DevNode_PropertyW(uint node, ref PropertyKey key,
        out uint type, [Out] byte[] buffer, ref int length, int flags);

    private static string[] PresentDevices()
    {
        const int Present = 0x100, BufferSmall = 0x1A;
        for (int attempt = 0; attempt < 3; attempt++)
        {
            int length;
            if (CM_Get_Device_ID_List_SizeW(out length, null, Present) != 0) break;
            char[] buffer = new char[length];
            int status = CM_Get_Device_ID_ListW(null, buffer, length, Present);
            if (status == BufferSmall) continue; // A device arrived between calls.
            if (status == 0)
                return new string(buffer).Split(new char[] { '\0' }, StringSplitOptions.RemoveEmptyEntries);
            break;
        }
        throw new InvalidOperationException("Unable to enumerate Windows devices.");
    }

    private static byte[] Read(uint node, PropertyKey key, uint expectedType, int capacity)
    {
        uint type;
        int length = capacity;
        byte[] data = new byte[capacity];
        if (CM_Get_DevNode_PropertyW(node, ref key, out type, data, ref length, 0) != 0 ||
            type != expectedType || length < 1) return null;
        Array.Resize(ref data, length);
        return data;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct CompositeKey
    {
        public PropertyKey Key;
        public uint Store;
        public IntPtr Locale;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct Property
    {
        public CompositeKey Key;
        public uint Type, Size;
        public IntPtr Buffer;
    }

    [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern int DevGetObjectProperties(uint objectType, string id, uint flags,
        uint requested, ref CompositeKey key, out uint count, out IntPtr properties);

    [DllImport("cfgmgr32.dll")]
    private static extern void DevFreeObjectProperties(uint count, IntPtr properties);

    private static bool IsConnected(Guid container)
    {
        const uint DeviceContainer = 2, BooleanType = 17;
        // DEVPKEY_DeviceContainer_IsConnected belongs to the container, not the battery service.
        var key = new CompositeKey { Key = new PropertyKey("78C34FC8-104A-4ACA-9EA4-524D52996E57", 55) };
        uint count;
        IntPtr properties;
        if (DevGetObjectProperties(DeviceContainer, container.ToString("B"), 0, 1,
            ref key, out count, out properties) < 0) return false;
        try
        {
            if (count != 1 || properties == IntPtr.Zero) return false;
            var value = (Property)Marshal.PtrToStructure(properties, typeof(Property));
            return value.Type == BooleanType && value.Size == 1 && value.Buffer != IntPtr.Zero &&
                Marshal.ReadByte(value.Buffer) != 0;
        }
        finally { DevFreeObjectProperties(count, properties); }
    }


    internal sealed class Device
    {
        public Guid ContainerId;
        public string Name;
        public int? Level;
    }

    public static Dictionary<string, int> Scan()
    {
        const uint ByteType = 3, GuidType = 13, StringType = 18;
        var groups = new Dictionary<string, Device>(StringComparer.OrdinalIgnoreCase);
        foreach (string id in PresentDevices())
        {
            if (!id.StartsWith(@"BTHENUM\", StringComparison.OrdinalIgnoreCase) &&
                !id.StartsWith(@"BTHLEENUM\", StringComparison.OrdinalIgnoreCase)) continue;
            uint node;
            if (CM_Locate_DevNodeW(out node, id, 0) != 0) continue;
            byte[] container = Read(node, Container, GuidType, 16);
            Guid group = container != null && container.Length == 16 ? new Guid(container) : Guid.Empty;
            string key = group == Guid.Empty ? id : group.ToString();
            Device device;
            if (!groups.TryGetValue(key, out device)) groups[key] = device = new Device { ContainerId = group };

            // Battery reports can come from a child service rather than the named device.
            byte[] level = Read(node, Battery, ByteType, 1);
            bool source = !device.Level.HasValue && level != null && level[0] <= 100;
            if (source) device.Level = level[0];
            if (id.IndexOf(@"\Dev_", StringComparison.OrdinalIgnoreCase) >= 0 ||
                (source && device.Name == null))
            {
                byte[] name = Read(node, FriendlyName, StringType, 2048);
                if (name != null) device.Name = Encoding.Unicode.GetString(name).TrimEnd('\0');
            }
        }

        return ConnectedReadings(groups.Values, IsConnected);
    }

    internal static Dictionary<string, int> ConnectedReadings(IEnumerable<Device> devices, Func<Guid, bool> connected)
    {
        var result = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        foreach (Device device in devices)
        {
            if (!device.Level.HasValue || device.ContainerId == Guid.Empty || !connected(device.ContainerId)) continue;
            string name = String.IsNullOrWhiteSpace(device.Name) ? "Bluetooth" : device.Name;
            string label = name;
            for (int i = 2; result.ContainsKey(label); i++) label = name + " (" + i + ")";
            result.Add(label, device.Level.Value);
        }
        return result;
    }
}
